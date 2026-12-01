import 'package:flutter/material.dart';

import '../data/store.dart';
import '../models/campaign.dart';
import '../services/auth_service.dart';
import '../theme/paper.dart';
import '../theme/tokens.dart';
import '../widgets/confirm.dart';
import '../widgets/hp_bar.dart';
import '../widgets/page_header.dart';
import '../widgets/snack.dart';
import 'campaign_form_screen.dart';
import 'sheet.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  final _store = VellumStore();

  Future<void> _create() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const CampaignFormScreen()),
    );
    if (id == null || !mounted) return;
    await _openSheet(id);
  }

  Future<void> _openSheet(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampaignSheetScreen(campaignId: id),
      ),
    );
  }

  Future<void> _confirmDelete(Campaign campaign) async {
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
      showSnack(context, '${campaign.title} foi apagada.');
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Não foi possível excluir. Tente de novo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Paper(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: 'Campanhas',
                    trailing: IconButton(
                      tooltip: 'Sair',
                      onPressed: () => AuthService().signOut(),
                      icon: const Icon(Icons.logout),
                    ),
                  ),
                  const SizedBox(height: VellumSpace.lg),
                  IndexAction(label: 'Nova campanha', onPressed: _create),
                  Expanded(
                    child: StreamBuilder<List<Campaign>>(
                      stream: _store.watchCampaigns(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return _ErrorState(onRetry: () => setState(() {}));
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 1.6,
                            ),
                          );
                        }
                        final campaigns = snapshot.data!;
                        if (campaigns.isEmpty) {
                          return _EmptyState(onCreate: _create);
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.only(top: VellumSpace.sm),
                          itemCount: campaigns.length,
                          separatorBuilder: (_, _) => const Rule(),
                          itemBuilder: (context, index) {
                            final campaign = campaigns[index];
                            return _CampaignEntry(
                              campaign: campaign,
                              onTap: () => _openSheet(campaign.id),
                              onDelete: () => _confirmDelete(campaign),
                            );
                          },
                        );
                      },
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
}

// Linha da lista de campanhas
class _CampaignEntry extends StatelessWidget {
  const _CampaignEntry({
    required this.campaign,
    required this.onTap,
    required this.onDelete,
  });

  final Campaign campaign;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final character = campaign.character;
    final name = character.name.trim();
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: VellumSpace.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: VellumColors.sepia.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                initial,
                style: VellumType.subtitle.copyWith(fontSize: 22),
              ),
            ),
            const SizedBox(width: VellumSpace.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(campaign.title, style: VellumType.subtitle),
                  const SizedBox(height: 2),
                  Text(
                    '${character.name} · ${character.subtitle}',
                    style: VellumType.section,
                  ),
                  const SizedBox(height: VellumSpace.sm),
                  Wrap(
                    spacing: VellumSpace.lg,
                    runSpacing: VellumSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      HpBar(hp: character.hp, maxHp: character.maxHp)
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Ações',
              icon: const Icon(Icons.more_horiz),
              onSelected: (_) => onDelete(),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Excluir campanha', style: VellumType.small),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SizedBox(
          width: double.infinity,
          child: RuleFrame(
            padding: const EdgeInsets.all(VellumSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('nenhuma campanha ainda', style: VellumType.section),
                const SizedBox(height: VellumSpace.md),
                const Text(
                  'Crie a primeira campanha!',
                  style: VellumType.body,
                ),
                const SizedBox(height: VellumSpace.xl),
                FilledButton(
                  onPressed: onCreate,
                  child: const Text('Criar campanha'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'não foi possível abrir as campanhas',
              style: VellumType.section,
            ),
            const SizedBox(height: VellumSpace.md),
            const Text(
              'Confira sua conexão e tente de novo.',
              style: VellumType.body,
            ),
            const SizedBox(height: VellumSpace.lg),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}
