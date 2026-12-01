import 'package:flutter/material.dart';

import '../data/srd.dart';
import '../data/srd_entries.dart';
import '../data/store.dart';
import '../models/campaign.dart';
import '../models/character.dart';
import '../services/helpers.dart';
import '../theme/paper.dart';
import '../theme/tokens.dart';
import '../widgets/book_tabs.dart';
import '../widgets/confirm.dart';
import '../widgets/hp_bar.dart';
import '../widgets/page_header.dart';
import '../widgets/snack.dart';
import '../widgets/srd_glossary.dart';
import 'inventory_tab.dart';
import 'oracle_tab.dart';

class CampaignSheetScreen extends StatefulWidget {
  const CampaignSheetScreen({super.key, required this.campaignId});

  final String campaignId;

  @override
  State<CampaignSheetScreen> createState() => _CampaignSheetScreenState();
}

class _CampaignSheetScreenState extends State<CampaignSheetScreen> {
  final _store = VellumStore();

  static const _pageWidth = 640.0;

  final _oracleKey = GlobalKey<OracleTabState>();

  int _index = 0;

  Future<void> _edit(Campaign campaign) async {
    final result = await showDialog<_Edit>(
      context: context,
      builder: (_) => _EditDialog(campaign: campaign),
    );
    if (result == null) return;

    try {
      await _store.editCampaign(
        campaign.id,
        title: result.title.isEmpty
            ? Campaign.defaultTitle(result.name)
            : result.title,
        characterName: result.name,
      );
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Não foi possível guardar. Tente de novo.');
    }
  }

  Future<void> _delete(Campaign campaign) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Excluir ${campaign.title}?',
      message: 'O personagem, o inventário e toda a história com o oráculo '
          'serão apagados. Não há como desfazer.',
      confirmLabel: 'Excluir',
    );
    if (!confirmed) return;

    try {
      await _store.deleteCampaign(campaign.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Não foi possível excluir. Tente de novo.');
    }
  }

  // Painel de melhoria
  Future<void> _spendAsi(Campaign campaign) async {
    final increases = await showDialog<Map<Ability, int>>(
      context: context,
      builder: (_) => _AsiDialog(character: campaign.character),
    );
    if (increases == null || increases.isEmpty) return;

    final before = campaign.character;
    final after = before.withAbilityIncreases(increases);

    try {
      await _store.saveCharacter(campaign.id, after);
      if (!mounted) return;
      showSnack(context, _asiSummary(before, after));
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Não foi possível guardar a melhoria. Tente de novo.');
    }
  }

  String _asiSummary(Character before, Character after) {
    final parts = [
      for (final ability in Ability.values)
        if (after.score(ability) != before.score(ability))
          '${ability.code} +${after.score(ability) - before.score(ability)}',
      if (after.maxHp != before.maxHp) 'PV máximo +${after.maxHp - before.maxHp}',
    ];
    return parts.isEmpty ? 'Melhoria guardada.' : parts.join(' · ');
  }

  // Usar item
  void _useItem(String itemName) {
    setState(() => _index = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _oracleKey.currentState?.sendAction('Uso $itemName.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Campaign?>(
      stream: _store.watchCampaign(widget.campaignId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Paper(
              child: Center(
                child: Text(
                  'Não foi possível abrir esta campanha.',
                  style: VellumType.body,
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Paper(
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 1.6),
              ),
            ),
          );
        }

        final campaign = snapshot.data;
        if (campaign == null) {
          return Scaffold(
            body: Paper(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Esta campanha não existe mais.',
                      style: VellumType.body,
                    ),
                    const SizedBox(height: VellumSpace.lg),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Voltar às campanhas'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return _buildSheet(campaign);
      },
    );
  }

  Widget _header(Campaign campaign, bool onNight) {
    return PageHeader(
      title: campaign.title,
      onNight: onNight,
      onBack: () => Navigator.of(context).pop(),
      trailing: PopupMenuButton<String>(
        tooltip: 'Ações',
        icon: Icon(
          Icons.more_horiz,
          color: onNight ? VellumColors.nightText : VellumColors.ink,
        ),
        onSelected: (value) =>
            value == 'edit' ? _edit(campaign) : _delete(campaign),
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'edit',
            child: Text('Editar campanha', style: VellumType.small),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: Text('Excluir campanha', style: VellumType.small),
          ),
        ],
      ),
    );
  }

  Widget _oracle(Campaign campaign) {
    return OracleTab(key: _oracleKey, campaign: campaign);
  }

  Widget _ficha(Campaign campaign) {
    return _FichaTab(
      campaign: campaign,
      onEdit: () => _edit(campaign),
      onSpendAsi: () => _spendAsi(campaign),
    );
  }

  Widget _inventory(Campaign campaign) {
    return InventoryTab(
      campaignId: campaign.id,
      onUse: (item) => _useItem(item.name),
    );
  }

  Widget _buildSheet(Campaign campaign) {
    final onNight = _index == 0;

    return Scaffold(
      body: Paper(
        color: onNight ? VellumColors.night : VellumColors.page,
        fiberOpacity: onNight ? 0 : 0.055,
        padding: EdgeInsets.zero,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _pageWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      VellumSpace.lg,
                      VellumSpace.md,
                      VellumSpace.sm,
                      0,
                    ),
                    child: _header(campaign, onNight),
                  ),
                  const SizedBox(height: VellumSpace.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: VellumSpace.lg,
                    ),
                    child: BookTabs(
                      labels: const ['oráculo', 'ficha', 'inventário'],
                      index: _index,
                      onNight: onNight,
                      onChanged: (index) => setState(() => _index = index),
                    ),
                  ),
                  const SizedBox(height: VellumSpace.sm),
                  Expanded(
                    child: IndexedStack(
                      index: _index,
                      children: [
                        _oracle(campaign),
                        _page(_ficha(campaign)),
                        _page(_inventory(campaign)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(Widget child) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        VellumSpace.margin,
        0,
        VellumSpace.margin,
        0,
      ),
      child: child,
    );
  }
}

// Aba da ficha
class _FichaTab extends StatelessWidget {
  const _FichaTab({
    required this.campaign,
    required this.onEdit,
    required this.onSpendAsi,
  });

  final Campaign campaign;
  final VoidCallback onEdit;
  final VoidCallback onSpendAsi;

  String _modifier(int score) => signed(Character.modifier(score));

  void _showGlossary(BuildContext context, Character character) {
    final bonuses = <String>[
      for (final ability in Ability.values)
        if ((character.racialBonuses[ability.id] ?? 0) != 0)
          '+${character.racialBonuses[ability.id]} ${ability.code}',
    ];

    showSrdGlossary(
      context,
      title: 'Ascendência e classe',
      intro: 'O verbete do seu personagem.',
      items: [
        SrdGlossaryItem(
          id: character.ancestryId,
          name: character.ancestry,
          mechanics: bonuses.isEmpty ? '' : '${bonuses.join(', ')}.',
          entry: SrdEntries.ancestry(character.ancestryId),
        ),
        SrdGlossaryItem(
          id: character.classId,
          name: character.className,
          mechanics: 'dado de vida d${character.hitDie}.',
          entry: SrdEntries.dndClass(character.classId),
        ),
      ],
    );
  }

  Widget _attributeRow(Character character, List<Ability> abilities) {
    return IntrinsicHeight(
      child: Row(
        children: [
          for (var i = 0; i < abilities.length; i++) ...[
            if (i > 0)
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: VellumColors.sepia.withValues(alpha: 0.3),
              ),
            Expanded(
              child: _Attribute(
                label: abilities[i].code,
                value: character.score(abilities[i]),
                modifier: _modifier(character.score(abilities[i])),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final character = campaign.character;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: VellumSpace.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: VellumSpace.lg),
          Text(character.name, style: VellumType.title),
          const SizedBox(height: VellumSpace.xs),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        character.subtitle,
                        style: VellumType.section,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _showGlossary(context, character),
                      icon: const Icon(Icons.info_outline, size: 16),
                      color: VellumColors.sepia,
                      tooltip: 'O que é ${character.ancestry} e '
                          '${character.className}',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              HpBar(hp: character.hp, maxHp: character.maxHp, width: 120),
            ],
          ),
          const SizedBox(height: VellumSpace.xxl),
          const SectionLabel('atributos'),
          const SizedBox(height: VellumSpace.lg),
          RuleFrame(
            padding: const EdgeInsets.symmetric(vertical: VellumSpace.lg),
            child: Column(
              children: [
                _attributeRow(character, const [
                  Ability.str,
                  Ability.dex,
                  Ability.con,
                ]),
                const SizedBox(height: VellumSpace.md),
                const Rule(
                  indent: VellumSpace.lg,
                  endIndent: VellumSpace.lg,
                ),
                const SizedBox(height: VellumSpace.md),
                _attributeRow(character, const [
                  Ability.intelligence,
                  Ability.wis,
                  Ability.cha,
                ]),
              ],
            ),
          ),
          const SizedBox(height: VellumSpace.xxl),
          if (character.pendingAsi > 0) ...[
            const SectionLabel('melhoria de atributo'),
            const SizedBox(height: VellumSpace.md),
            _AsiPanel(character: character, onSpend: onSpendAsi),
            const SizedBox(height: VellumSpace.xxl),
          ],
          const SizedBox(height: VellumSpace.xl),
          OutlinedButton(
            onPressed: onEdit,
            child: const Text('Editar campanha'),
          ),
        ],
      ),
    );
  }
}

class _Attribute extends StatelessWidget {
  const _Attribute({
    required this.label,
    required this.value,
    required this.modifier,
  });

  final String label;
  final int value;
  final String modifier;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: VellumType.section),
        const SizedBox(height: VellumSpace.xs),
        Text(
          '$value',
          style: VellumType.dice.copyWith(fontSize: 34),
        ),
        Text(
          modifier,
          style: VellumType.data.copyWith(color: VellumColors.sepia),
        ),
      ],
    );
  }
}

// Painel de melhoria pendente
class _AsiPanel extends StatelessWidget {
  const _AsiPanel({required this.character, required this.onSpend});

  final Character character;
  final VoidCallback onSpend;

  @override
  Widget build(BuildContext context) {
    final points = character.pendingAsi;

    return RuleFrame(
      padding: const EdgeInsets.all(VellumSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$points',
                style: VellumType.dice.copyWith(
                  fontSize: 32,
                  color: VellumColors.verdigris,
                ),
              ),
              const SizedBox(width: VellumSpace.sm),
              Expanded(
                child: Text(
                  points == 1
                      ? 'ponto de melhoria por distribuir'
                      : 'pontos de melhoria por distribuir',
                  style: VellumType.data,
                ),
              ),
            ],
          ),
          const SizedBox(height: VellumSpace.sm),
          Text(
            'A subida de nível rendeu pontos para os atributos. Nenhum passa '
            'de 20; o que não couber fica guardado. Subir CON também aumenta '
            'o PV, retroativo a todos os níveis.',
            style: VellumType.marginal,
          ),
          const SizedBox(height: VellumSpace.md),
          OutlinedButton(
            onPressed: onSpend,
            child: const Text('Distribuir pontos'),
          ),
        ],
      ),
    );
  }
}

// Distribui os pontos de melhoria
class _AsiDialog extends StatefulWidget {
  const _AsiDialog({required this.character});

  final Character character;

  @override
  State<_AsiDialog> createState() => _AsiDialogState();
}

class _AsiDialogState extends State<_AsiDialog> {
  final _increases = <Ability, int>{};

  Character get _character => widget.character;

  int get _spent =>
      _increases.values.fold(0, (total, value) => total + value);

  int get _remaining => _character.pendingAsi - _spent;

  void _step(Ability ability, int delta) {
    final current = _increases[ability] ?? 0;
    final next = current + delta;
    if (next < 0) return;

    final score = _character.score(ability) + next;
    if (delta > 0 && (_remaining <= 0 || score > Character.abilityCap)) {
      return;
    }

    setState(() {
      if (next == 0) {
        _increases.remove(ability);
      } else {
        _increases[ability] = next;
      }
    });
  }

  void _submit() {
    if (_spent == 0) return;
    Navigator.of(context).pop(Map<Ability, int>.of(_increases));
  }

  @override
  Widget build(BuildContext context) {
    final preview =
        _spent == 0 ? null : _character.withAbilityIncreases(_increases);
    final hpGain = preview == null ? 0 : preview.maxHp - _character.maxHp;

    return AlertDialog(
      title: const Text('Melhoria de atributo'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      'Cada ponto aumenta um atributo em 1. O teto é 20.',
                      style: VellumType.marginal,
                    ),
                  ),
                  const SizedBox(width: VellumSpace.lg),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'pontos restantes',
                        style: VellumType.section,
                      ),
                      Text(
                        '$_remaining',
                        key: const ValueKey('asi-remaining'),
                        style: VellumType.data.copyWith(
                          fontSize: 28,
                          letterSpacing: 0,
                          color: _remaining == 0
                              ? VellumColors.verdigris
                              : VellumColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: VellumSpace.md),
              for (final ability in Ability.values)
                _AsiRow(
                  ability: ability,
                  score: _character.score(ability),
                  increase: _increases[ability] ?? 0,
                  canIncrease: _remaining > 0 &&
                      _character.score(ability) +
                              (_increases[ability] ?? 0) <
                          Character.abilityCap,
                  canDecrease: (_increases[ability] ?? 0) > 0,
                  onIncrease: () => _step(ability, 1),
                  onDecrease: () => _step(ability, -1),
                ),
              if (hpGain != 0) ...[
                const SizedBox(height: VellumSpace.md),
                Text(
                  'PV máximo: ${_character.maxHp} → ${preview!.maxHp}, '
                  'retroativo aos ${_character.level} níveis.',
                  style: VellumType.small.copyWith(
                    color: VellumColors.verdigris,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _spent == 0 ? null : _submit,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _AsiRow extends StatelessWidget {
  const _AsiRow({
    required this.ability,
    required this.score,
    required this.increase,
    required this.canIncrease,
    required this.canDecrease,
    required this.onIncrease,
    required this.onDecrease,
  });

  final Ability ability;
  final int score;
  final int increase;
  final bool canIncrease;
  final bool canDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  String get _modifier => signed(Character.modifier(score + increase));

  Widget _step({
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        iconSize: 18,
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: VellumSpace.xs),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: VellumColors.sepia.withValues(alpha: 0.25),
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(ability.code, style: VellumType.section),
          ),
          Expanded(
            child: Text(
              ability.label,
              overflow: TextOverflow.ellipsis,
              style: VellumType.small,
            ),
          ),
          _step(
            tooltip: 'Diminuir ${ability.label}',
            icon: Icons.remove,
            onPressed: canDecrease ? onDecrease : null,
          ),
          SizedBox(
            width: 44,
            child: Text(
              '${score + increase}',
              textAlign: TextAlign.center,
              style: VellumType.subtitle,
            ),
          ),
          _step(
            tooltip: 'Aumentar ${ability.label}',
            icon: Icons.add,
            onPressed: canIncrease ? onIncrease : null,
          ),
          SizedBox(
            width: 44,
            child: Text(
              _modifier,
              textAlign: TextAlign.right,
              style: VellumType.data.copyWith(
                color: increase > 0
                    ? VellumColors.verdigris
                    : VellumColors.sepia,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Edit {
  const _Edit({required this.title, required this.name});
  final String title;
  final String name;
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.campaign});

  final Campaign campaign;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.campaign.title);
  late final _name =
      TextEditingController(text: widget.campaign.character.name);

  @override
  void dispose() {
    _title.dispose();
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _Edit(
        title: _title.text.trim(),
        name: _name.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar campanha'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VellumField(label: 'nome da campanha', controller: _title),
                const SizedBox(height: VellumSpace.lg),
                VellumField(
                  label: 'nome do personagem',
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Todo personagem precisa de um nome.'
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}
