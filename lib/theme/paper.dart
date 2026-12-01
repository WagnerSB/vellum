import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tokens.dart';

// Fundo de papel
class Paper extends StatelessWidget {
  const Paper({
    super.key,
    required this.child,
    this.color = VellumColors.page,
    this.fiberOpacity = 0.055,
    this.padding = const EdgeInsets.fromLTRB(
      VellumSpace.margin,
      VellumSpace.lg,
      VellumSpace.lg,
      VellumSpace.lg,
    ),
  });

  final Widget child;
  final Color color;
  final double fiberOpacity;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: CustomPaint(
        painter: PaperGrainPainter(opacity: fiberOpacity),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

// Textura de fibras
class PaperGrainPainter extends CustomPainter {
  const PaperGrainPainter({required this.opacity});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(11);
    final paint = Paint()
      ..color = VellumColors.sepia.withValues(alpha: opacity)
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;

    final count = (size.width * size.height / 1100).clamp(120, 900).toInt();

    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final length = 2 + rnd.nextDouble() * 6;
      final angle = (rnd.nextDouble() - 0.5) * 0.7;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + length * math.cos(angle), y + length * math.sin(angle)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PaperGrainPainter old) => old.opacity != opacity;
}

// Moldura de filete duplo
class RuleFrame extends StatelessWidget {
  const RuleFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(VellumSpace.lg),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const RuleFramePainter(),
      child: Padding(padding: padding, child: child),
    );
  }
}

class RuleFramePainter extends CustomPainter {
  const RuleFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const color = VellumColors.sepia;
    const gap = 3.0;
    const wobble = 0.7;
    final rnd = math.Random(3);
    final outer = (Offset.zero & size).deflate(0.6);
    final inner = outer.deflate(gap);

    final thick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = color.withValues(alpha: 0.75);

    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = color.withValues(alpha: 0.45);

    canvas.drawPath(handDrawnRect(outer, rnd, wobble), thick);
    canvas.drawPath(handDrawnRect(inner, rnd, wobble), thin);
  }

  @override
  bool shouldRepaint(RuleFramePainter old) => false;
}

// Retângulo levemente torto
Path handDrawnRect(Rect r, math.Random rnd, double amp) {
  double j() => (rnd.nextDouble() - 0.5) * 2 * amp;
  final path = Path()
    ..moveTo(r.left + j(), r.top + j())
    ..cubicTo(
      r.left + r.width * 0.33 + j(),
      r.top + j(),
      r.left + r.width * 0.66 + j(),
      r.top + j(),
      r.right + j(),
      r.top + j(),
    )
    ..cubicTo(
      r.right + j(),
      r.top + r.height * 0.33 + j(),
      r.right + j(),
      r.top + r.height * 0.66 + j(),
      r.right + j(),
      r.bottom + j(),
    )
    ..cubicTo(
      r.left + r.width * 0.66 + j(),
      r.bottom + j(),
      r.left + r.width * 0.33 + j(),
      r.bottom + j(),
      r.left + j(),
      r.bottom + j(),
    )
    ..cubicTo(
      r.left + j(),
      r.top + r.height * 0.66 + j(),
      r.left + j(),
      r.top + r.height * 0.33 + j(),
      r.left + j(),
      r.top + j(),
    );
  return path;
}

// Filete fino
class Rule extends StatelessWidget {
  const Rule({super.key, this.indent = 0, this.endIndent = 0});

  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent, right: endIndent),
      child: Container(
        height: 1,
        color: VellumColors.sepia.withValues(alpha: 0.35),
      ),
    );
  }
}

// Rótulo de seção
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: VellumType.section),
        const SizedBox(width: VellumSpace.md),
        Expanded(child: Rule()),
      ],
    );
  }
}

// Seletor com glossário
class VellumSelect<T> extends StatelessWidget {
  const VellumSelect({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.hint,
    this.validator,
    this.subtitleOf,
    this.onInfo,
  });

  final String label;
  final T? value;
  final String? hint;

  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final String? Function(T?)? validator;

  final String Function(T)? subtitleOf;

  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final subtitles = subtitleOf;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: VellumType.section),
            if (onInfo != null) ...[
              const Spacer(),
              TextButton(
                onPressed: onInfo,
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: VellumSpace.xs,
                    vertical: 2,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: VellumColors.vermillion,
                ),
                child: Text(
                  'Ver todas',
                  style: VellumType.data.copyWith(
                    fontSize: 11,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: VellumSpace.xs),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          borderRadius: BorderRadius.zero,
          dropdownColor: VellumColors.page,
          itemHeight: subtitles == null ? null : 64,
          icon: const Icon(Icons.expand_more, size: 18),
          style: VellumType.body,
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  style: VellumType.body.copyWith(
                    color: VellumColors.sepia.withValues(alpha: 0.6),
                  ),
                ),
          validator: validator,
          onChanged: onChanged,
          selectedItemBuilder: subtitles == null
              ? null
              : (context) => [
                    for (final (_, text) in items) Text(text),
                  ],
          items: [
            for (final (item, text) in items)
              DropdownMenuItem<T>(
                value: item,
                child: subtitles == null
                    ? Text(text)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(text),
                          Text(
                            subtitles(item),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: VellumType.marginal.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
              ),
          ],
        ),
      ],
    );
  }
}

// Campo de texto
class VellumField extends StatelessWidget {
  const VellumField({
    super.key,
    required this.label,
    this.controller,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.hint,
    this.enabled = true,
    this.autofillHints,
    this.onFieldSubmitted,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final String? hint;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final void Function(String)? onFieldSubmitted;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: VellumType.section),
        const SizedBox(height: VellumSpace.xs),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          enabled: enabled,
          autofillHints: autofillHints,
          onFieldSubmitted: onFieldSubmitted,
          textCapitalization: textCapitalization,
          style: VellumType.body,
          cursorColor: VellumColors.ink,
          cursorWidth: 1,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}
