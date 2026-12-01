import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class BookTabs extends StatelessWidget {
  const BookTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.onNight = false,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  final bool onNight;

  @override
  Widget build(BuildContext context) {
    final active = onNight ? VellumColors.nightText : VellumColors.ink;
    final idle = onNight
        ? VellumColors.nightText.withValues(alpha: 0.55)
        : VellumColors.sepia;
    final mark = onNight ? VellumColors.nightText : VellumColors.vermillion;
    final hairline = onNight
        ? VellumColors.nightText.withValues(alpha: 0.18)
        : VellumColors.sepia.withValues(alpha: 0.25);

    // A linha embaixo marca a aba ativa
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: VellumSpace.md),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: i == index ? mark : hairline,
                      width: i == index ? 2 : 1,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: VellumSpace.xs,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[i],
                      style: VellumType.section.copyWith(
                        color: i == index ? active : idle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
