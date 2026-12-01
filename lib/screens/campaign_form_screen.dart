import 'package:flutter/material.dart';

import '../data/srd.dart';
import '../data/srd_entries.dart';
import '../data/store.dart';
import '../models/character.dart';
import '../services/helpers.dart';
import '../theme/paper.dart';
import '../theme/tokens.dart';
import '../widgets/page_header.dart';
import '../widgets/srd_glossary.dart';

class CampaignFormScreen extends StatefulWidget {
  const CampaignFormScreen({super.key});

  @override
  State<CampaignFormScreen> createState() => _CampaignFormScreenState();
}

class _CampaignFormScreenState extends State<CampaignFormScreen> {
  final _store = VellumStore();
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _name = TextEditingController();

  Ancestry? _ancestry;
  DndClass? _class;
  final Map<Ability, int> _base = {
    for (final ability in Ability.values) ability: PointBuy.min,
  };
  Set<Ability> _picks = {};

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _name.dispose();
    super.dispose();
  }

  int get _remaining => PointBuy.remaining(_base.values);

  Map<Ability, int> get _bonuses => _ancestry?.bonusesWith(_picks) ?? const {};

  int _finalScore(Ability ability) =>
      _base[ability]! + (_bonuses[ability] ?? 0);

  int? get _startingHp {
    final dndClass = _class;
    if (dndClass == null) return null;
    return Srd.startingHp(
      hitDie: dndClass.hitDie,
      con: _finalScore(Ability.con),
    );
  }

  void _step(Ability ability, int delta) {
    setState(() {
      final next = _base[ability]! + delta;

      if (next < PointBuy.min || next > PointBuy.max) return;
      if (delta > 0 && !PointBuy.canIncrease(_base[ability]!, _remaining)) {
        return;
      }
      _base[ability] = next;
    });
  }

  void _togglePick(Ability ability) {
    final choice = _ancestry?.choice;
    if (choice == null) return;
    setState(() {
      final next = Set<Ability>.of(_picks);
      if (!next.remove(ability) && next.length < choice.choose) {
        next.add(ability);
      }
      _picks = next;
    });
  }

  // Valida e grava a campanha
  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final choice = _ancestry!.choice;
    if (choice != null && _picks.length != choice.choose) {
      setState(
        () => _error =
            'Escolha ${choice.choose} atributos para o bônus de ${_ancestry!.name}.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final character = Character.create(
      name: _name.text,
      ancestry: _ancestry!,
      dndClass: _class!,
      baseScores: _base,
      picks: _picks,
    );

    try {
      final id = await _store.createCampaign(
        title: _title.text,
        character: character,
      );
      if (!mounted) return;
      Navigator.of(context).pop(id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Não foi possível criar a campanha. Confira a conexão.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildForm();
  }

  List<SrdGlossaryItem> _ancestryItems() => [
    for (final item in srdAncestries)
      SrdGlossaryItem(
        id: item.id,
        name: item.name,
        mechanics: [
          if (item.bonusSummary.isNotEmpty) '${item.bonusSummary}.',
          'Deslocamento ${item.speed} pés.',
        ].join(' '),
        entry: SrdEntries.ancestry(item.id),
      ),
  ];

  List<SrdGlossaryItem> _classItems() => [
    for (final item in srdClasses)
      SrdGlossaryItem(
        id: item.id,
        name: item.name,
        mechanics: 'dado de vida d${item.hitDie}.',
        entry: SrdEntries.dndClass(item.id),
      ),
  ];

  static SrdGlossaryItem? _find(List<SrdGlossaryItem> items, String? id) {
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Widget _buildForm() {
    final ancestry = _ancestry;
    final dndClass = _class;
    final hp = _startingHp;
    final ancestryItems = _ancestryItems();
    final classItems = _classItems();
    final ancestryItem = _find(ancestryItems, ancestry?.id);
    final classItem = _find(classItems, dndClass?.id);

    return Scaffold(
      body: Paper(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(
                  right: VellumSpace.lg,
                  bottom: VellumSpace.xxl,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PageHeader(
                        title: 'Nova campanha',
                        onBack: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(height: VellumSpace.xl),
                      const SectionLabel('campanha'),
                      const SizedBox(height: VellumSpace.lg),
                      VellumField(
                        label: 'nome da campanha',
                        controller: _title,
                        hint: 'Opcional',
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: VellumSpace.xxl),
                      const SectionLabel('personagem'),
                      const SizedBox(height: VellumSpace.lg),
                      VellumField(
                        label: 'nome do personagem',
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Todo personagem precisa de um nome.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: VellumSpace.xl),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 480;

                          final ancestryField = VellumSelect<Ancestry>(
                            label: 'ascendência',
                            hint: 'Escolha',
                            value: ancestry,
                            items: [
                              for (final item in srdAncestries)
                                (item, item.name),
                            ],
                            subtitleOf: (item) =>
                                SrdEntries.ancestry(item.id).tagline,
                            onInfo: () => showSrdGlossary(
                              context,
                              title: 'Ascendências',
                              intro:
                                  'O que cada povo representa e o que ele '
                                  'soma à ficha.',
                              items: ancestryItems,
                              selectedId: ancestry?.id,
                            ),
                            validator: (value) => value == null
                                ? 'Escolha uma ascendência.'
                                : null,
                            onChanged: (value) => setState(() {
                              _ancestry = value;
                              _picks = {};
                            }),
                          );

                          final classField = VellumSelect<DndClass>(
                            label: 'classe',
                            hint: 'Escolha',
                            value: dndClass,
                            items: [
                              for (final item in srdClasses) (item, item.name),
                            ],
                            subtitleOf: (item) =>
                                SrdEntries.dndClass(item.id).tagline,
                            onInfo: () => showSrdGlossary(
                              context,
                              title: 'Classes',
                              intro:
                                  'O que cada classe faz e como ela costuma '
                                  'jogar.',
                              items: classItems,
                              selectedId: dndClass?.id,
                            ),
                            validator: (value) =>
                                value == null ? 'Escolha uma classe.' : null,
                            onChanged: (value) =>
                                setState(() => _class = value),
                          );

                          if (stacked) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ancestryField,
                                const SizedBox(height: VellumSpace.xl),
                                classField,
                              ],
                            );
                          }

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: ancestryField),
                              const SizedBox(width: VellumSpace.xl),
                              Expanded(child: classField),
                            ],
                          );
                        },
                      ),
                      if (ancestryItem != null || classItem != null) ...[
                        const SizedBox(height: VellumSpace.sm),
                        if (ancestryItem != null)
                          SrdEntryPreview(
                            item: ancestryItem,
                            onOpen: () =>
                                showSrdEntry(context, item: ancestryItem),
                          ),
                        if (ancestryItem != null && classItem != null)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: VellumSpace.xs,
                            ),
                            child: Rule(),
                          ),
                        if (classItem != null)
                          SrdEntryPreview(
                            item: classItem,
                            onOpen: () =>
                                showSrdEntry(context, item: classItem),
                          ),
                      ],
                      if (ancestry?.choice != null) ...[
                        const SizedBox(height: VellumSpace.lg),
                        _picker(ancestry!),
                      ],
                      const SizedBox(height: VellumSpace.xxl),
                      const SectionLabel('atributos'),
                      const SizedBox(height: VellumSpace.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              'Todos começam em 8 e vão até 15. A ascendência '
                              'soma o bônus por cima.',
                              style: VellumType.marginal,
                            ),
                          ),
                          const SizedBox(width: VellumSpace.lg),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'pontos para gastar',
                                style: VellumType.section,
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '$_remaining',
                                    key: const ValueKey('points-remaining'),
                                    style: VellumType.dice.copyWith(
                                      fontSize: 32,
                                      color: _remaining == 0
                                          ? VellumColors.verdigris
                                          : VellumColors.ink,
                                    ),
                                  ),
                                  Text(
                                    ' de ${PointBuy.budget}',
                                    style: VellumType.data,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: VellumSpace.md),
                      for (final ability in Ability.values)
                        _AttributeRow(
                          ability: ability,
                          base: _base[ability]!,
                          bonus: _bonuses[ability] ?? 0,
                          canIncrease: PointBuy.canIncrease(
                            _base[ability]!,
                            _remaining,
                          ),
                          canDecrease: PointBuy.canDecrease(_base[ability]!),
                          onIncrease: () => _step(ability, 1),
                          onDecrease: () => _step(ability, -1),
                        ),
                      const SizedBox(height: VellumSpace.xl),
                      Row(
                        children: [
                          const Text(
                            'pontos de vida',
                            style: VellumType.section,
                          ),
                          const SizedBox(width: VellumSpace.md),
                          Text(
                            hp?.toString() ?? '-',
                            style: VellumType.subtitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: VellumSpace.xs),
                      if (_error != null) ...[
                        const SizedBox(height: VellumSpace.lg),
                        Text(
                          _error!,
                          style: VellumType.small.copyWith(
                            color: VellumColors.vermillion,
                          ),
                        ),
                      ],
                      const SizedBox(height: VellumSpace.xxl),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.6,
                                  color: VellumColors.page,
                                ),
                              )
                            : const Text('Criar campanha'),
                      ),
                      const SizedBox(height: VellumSpace.sm),
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _picker(Ancestry ancestry) {
    final choice = ancestry.choice!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Escolha ${choice.choose} atributos para +${choice.bonus} '
          '(${_picks.length}/${choice.choose})',
          style: VellumType.section,
        ),
        const SizedBox(height: VellumSpace.sm),
        Wrap(
          spacing: VellumSpace.sm,
          runSpacing: VellumSpace.sm,
          children: [
            for (final ability in choice.from)
              _PickChip(
                label: ability.code,
                selected: _picks.contains(ability),
                onTap: () => _togglePick(ability),
              ),
          ],
        ),
      ],
    );
  }
}

// Botão de escolha de atributo
class _PickChip extends StatelessWidget {
  const _PickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: VellumSpace.sm),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? VellumColors.ink : Colors.transparent,
            border: Border.all(color: VellumColors.ink),
          ),
          child: Text(
            label,
            style: VellumType.data.copyWith(
              color: selected ? VellumColors.page : VellumColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

// Linha de atributo
class _AttributeRow extends StatelessWidget {
  const _AttributeRow({
    required this.ability,
    required this.base,
    required this.bonus,
    required this.canIncrease,
    required this.canDecrease,
    required this.onIncrease,
    required this.onDecrease,
  });

  final Ability ability;
  final int base;
  final int bonus;
  final bool canIncrease;
  final bool canDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  @override
  Widget build(BuildContext context) {
    final total = base + bonus;
    final modifier = Srd.modifier(total);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: VellumSpace.xs),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: VellumColors.sepia.withValues(alpha: 0.25)),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(ability.code, style: VellumType.section),
          ),
          IconButton(
            tooltip: 'Diminuir ${ability.label}',
            onPressed: canDecrease ? onDecrease : null,
            icon: const Icon(Icons.remove, size: 18),
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$base',
              textAlign: TextAlign.center,
              style: VellumType.subtitle,
            ),
          ),
          IconButton(
            tooltip: 'Aumentar ${ability.label}',
            onPressed: canIncrease ? onIncrease : null,
            icon: const Icon(Icons.add, size: 18),
          ),
          const Spacer(),
          SizedBox(
            width: 44,
            child: Text(
              bonus > 0 ? '+$bonus' : '',
              textAlign: TextAlign.right,
              style: VellumType.data.copyWith(color: VellumColors.verdigris),
            ),
          ),
          const SizedBox(width: VellumSpace.md),
          SizedBox(
            width: 72,
            child: Text(
              '$total (${signed(modifier)})',
              textAlign: TextAlign.right,
              style: VellumType.data,
            ),
          ),
        ],
      ),
    );
  }
}
