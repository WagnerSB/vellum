import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class HpBar extends StatelessWidget {
  const HpBar({
    super.key,
    required this.hp,
    required this.maxHp,
    this.width = 72,
  });

  final int hp;
  final int maxHp;
  final double width;

  // Cor conforme a fração de PV
  Color get _color {
    final fraction = maxHp <= 0 ? 0.0 : (hp / maxHp).clamp(0.0, 1.0);
    if (fraction <= 0.25) return VellumColors.vermillion;
    if (fraction <= 0.5) return VellumColors.sepia;
    return VellumColors.verdigris;
  }

  @override
  Widget build(BuildContext context) {
    final fraction = maxHp <= 0 ? 0.0 : (hp / maxHp).clamp(0.0, 1.0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: width,
          height: 4,
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: VellumColors.sepia.withValues(alpha: 0.18),
                ),
              ),
              Positioned.fill(
                child: FractionallySizedBox(
                  widthFactor: fraction,
                  heightFactor: 1,
                  alignment: Alignment.centerLeft,
                  child: ColoredBox(color: _color),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: VellumSpace.sm),
        Text('$hp/$maxHp', style: VellumType.data),
      ],
    );
  }
}
