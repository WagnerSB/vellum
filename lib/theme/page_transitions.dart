import 'package:flutter/material.dart';

class VellumPageTransitionsBuilder extends PageTransitionsBuilder {
  const VellumPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Respeita menos movimento
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final curved = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, 0.67, curve: Curves.easeOut),
      reverseCurve: const Interval(0, 0.67, curve: Curves.easeIn),
    );

    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) => Opacity(
        opacity: curved.value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - curved.value)),
          child: child,
        ),
      ),
    );
  }
}

// Em todas as plataformas
const vellumPageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: VellumPageTransitionsBuilder(),
    TargetPlatform.iOS: VellumPageTransitionsBuilder(),
    TargetPlatform.windows: VellumPageTransitionsBuilder(),
    TargetPlatform.macOS: VellumPageTransitionsBuilder(),
    TargetPlatform.linux: VellumPageTransitionsBuilder(),
    TargetPlatform.fuchsia: VellumPageTransitionsBuilder(),
  },
);
