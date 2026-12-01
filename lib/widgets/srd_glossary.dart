import 'package:flutter/material.dart';

import '../data/srd_entries.dart';
import '../services/helpers.dart';
import '../theme/paper.dart';
import '../theme/tokens.dart';

// Opção do glossário
class SrdGlossaryItem {
  const SrdGlossaryItem({
    required this.id,
    required this.name,
    this.mechanics = '',
    required this.entry,
  });

  final String id;
  final String name;

  final String mechanics;
  final SrdEntry entry;

  String get preview => mechanics.isEmpty ? name : '$name: $mechanics';
}

// Abre o glossário
Future<void> showSrdGlossary(
  BuildContext context, {
  required String title,
  required String intro,
  required List<SrdGlossaryItem> items,
  String? selectedId,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _SrdDialog(
      title: title,
      intro: intro,
      items: items,
      selectedId: selectedId,
    ),
  );
}

Future<void> showSrdEntry(
  BuildContext context, {
  required SrdGlossaryItem item,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _SrdDialog(
      title: item.name,
      intro: item.mechanics,
      items: [item],
      single: true,
    ),
  );
}

// Resumo clicável de uma opção
class SrdEntryPreview extends StatelessWidget {
  const SrdEntryPreview({
    super.key,
    required this.item,
    required this.onOpen,
  });

  final SrdGlossaryItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: item.entry.description,
      waitDuration: const Duration(milliseconds: 600),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: VellumSpace.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.preview,
                      style: VellumType.data.copyWith(
                        color: VellumColors.sepia,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(item.entry.tagline, style: VellumType.marginal),
                  ],
                ),
              ),
              const SizedBox(width: VellumSpace.sm),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  'Ver',
                  style: VellumType.data.copyWith(
                    fontSize: 11,
                    color: VellumColors.vermillion,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Diálogo do glossário
class _SrdDialog extends StatelessWidget {
  const _SrdDialog({
    required this.title,
    required this.intro,
    required this.items,
    this.selectedId,
    this.single = false,
  });

  final String title;
  final String intro;
  final List<SrdGlossaryItem> items;
  final String? selectedId;
  final bool single;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: VellumSpace.lg,
        vertical: VellumSpace.xl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: VellumColors.page,
            border: Border.all(
              color: VellumColors.sepia.withValues(alpha: 0.55),
            ),
            boxShadow: [
              BoxShadow(
                color: VellumColors.ink.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Paper(
            padding: const EdgeInsets.fromLTRB(
              VellumSpace.lg,
              VellumSpace.lg,
              VellumSpace.lg,
              VellumSpace.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: VellumType.title.copyWith(fontSize: 24),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, size: 20),
                      color: VellumColors.sepia,
                      tooltip: 'Fechar',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
                if (intro.isNotEmpty) ...[
                  const SizedBox(height: VellumSpace.xs),
                  Text(capitalizeFirst(intro), style: VellumType.marginal),
                ],
                const SizedBox(height: VellumSpace.md),
                const Rule(),
                const SizedBox(height: VellumSpace.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: VellumSpace.md,
                              ),
                              child: Rule(),
                            ),
                          _EntryBlock(
                            item: items[i],
                            marked: items[i].id == selectedId,
                            showHeading: !single,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryBlock extends StatelessWidget {
  const _EntryBlock({
    required this.item,
    required this.marked,
    required this.showHeading,
  });

  final SrdGlossaryItem item;
  final bool marked;
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeading) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: VellumType.subtitle.copyWith(fontSize: 19),
                ),
              ),
            ],
          ),
          if (item.mechanics.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              item.mechanics,
              style: VellumType.data.copyWith(color: VellumColors.sepia),
            ),
          ],
          const SizedBox(height: VellumSpace.xs),
        ],
        Text(item.entry.tagline, style: VellumType.marginal),
        const SizedBox(height: VellumSpace.xs),
        Text(item.entry.description, style: VellumType.small),
        if (item.entry.traits.isNotEmpty) ...[
          const SizedBox(height: VellumSpace.sm),
          for (final trait in item.entry.traits)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '- ',
                    style: VellumType.data.copyWith(
                      color: VellumColors.sepia,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      trait,
                      style: VellumType.small.copyWith(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
