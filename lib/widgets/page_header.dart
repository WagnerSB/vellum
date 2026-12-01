import 'package:flutter/material.dart';

import '../theme/paper.dart';
import '../theme/tokens.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
    this.onNight = false,
  });

  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  final bool onNight;

  @override
  Widget build(BuildContext context) {
    // Cor do texto no modo noturno
    final ink = onNight ? VellumColors.nightText : VellumColors.ink;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onBack != null) ...[
          Padding(
            padding: const EdgeInsets.only(right: VellumSpace.sm),
            child: IconButton(
              tooltip: 'Voltar',
              color: ink,
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back),
            ),
          ),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: VellumType.title.copyWith(color: ink)),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

// Botão de ação do índice
class IndexAction extends StatelessWidget {
  const IndexAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TextButton(
          onPressed: onPressed,
          child: Text('+ $label'),
        ),
        const SizedBox(width: VellumSpace.md),
        const Expanded(child: Rule()),
      ],
    );
  }
}
