import 'package:flutter/material.dart';

import '../data/store.dart';
import '../models/inventory_item.dart';
import '../services/helpers.dart';
import '../theme/paper.dart';
import '../theme/tokens.dart';
import '../widgets/confirm.dart';
import '../widgets/snack.dart';

class InventoryTab extends StatefulWidget {
  const InventoryTab({
    super.key,
    required this.campaignId,
    this.onUse,
  });

  final String campaignId;

  final ValueChanged<InventoryItem>? onUse;

  @override
  State<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<InventoryTab> {
  final _store = VellumStore();

  Future<void> _use(InventoryItem item) async {
    try {
      await _store.consumeItem(widget.campaignId, item);
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Não foi possível usar o item. Tente de novo.');
      return;
    }
    widget.onUse?.call(item);
  }

  Future<void> _confirmDiscard(InventoryItem item) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Descartar ${item.name}?',
      message: 'O item sai do inventário. Para tê-lo de volta, só se a história '
          'o oferecer de novo.',
      confirmLabel: 'Descartar',
    );
    if (!confirmed) return;

    try {
      await _store.deleteItem(widget.campaignId, item.id);
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Não foi possível descartar o item.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<InventoryItem>>(
      stream: _store.watchItems(widget.campaignId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Não foi possível abrir o inventário.',
              style: VellumType.body,
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 1.6),
            ),
          );
        }

        final items = snapshot.data!;
        if (items.isEmpty) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: const Text(
                'O inventário está vazio.',
                style: VellumType.marginal,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(
            top: VellumSpace.md,
            bottom: VellumSpace.xl,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Rule(),
          itemBuilder: (context, index) {
            final item = items[index];
            return _ItemEntry(
              item: item,
              onUse: () => _use(item),
              onDiscard: () => _confirmDiscard(item),
            );
          },
        );
      },
    );
  }
}

// Uma linha do inventário
class _ItemEntry extends StatelessWidget {
  const _ItemEntry({
    required this.item,
    required this.onUse,
    required this.onDiscard,
  });

  final InventoryItem item;
  final VoidCallback onUse;
  final VoidCallback onDiscard;

  String get _weight {
    if (item.weight <= 0) return '-';
    final text = item.weight == item.weight.roundToDouble()
        ? item.weight.toStringAsFixed(0)
        : item.weight.toStringAsFixed(1);
    return '$text kg';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VellumSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: VellumType.bodyStrong),
                if (item.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    capitalizeFirst(item.description.trim()),
                    style: VellumType.marginal,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: VellumSpace.md),
          Text('${item.qty}×', style: VellumType.data),
          const SizedBox(width: VellumSpace.md),
          SizedBox(
            width: 52,
            child: Text(
              _weight,
              style: VellumType.data.copyWith(color: VellumColors.sepia),
              textAlign: TextAlign.right,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Ações',
            icon: const Icon(Icons.more_horiz, size: 18),
            onSelected: (value) => value == 'use' ? onUse() : onDiscard(),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'use',
                child: Text('Usar', style: VellumType.small),
              ),
              const PopupMenuItem(
                value: 'discard',
                child: Text('Descartar', style: VellumType.small),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
