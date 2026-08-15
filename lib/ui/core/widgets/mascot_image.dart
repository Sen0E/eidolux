import 'package:flutter/material.dart';

class MascotImage extends StatelessWidget {
  const MascotImage({
    super.key,
    required this.assetPath,
    this.semanticLabel = '影光灵宠蓝猫',
    this.alignment = Alignment.center,
  });

  final String assetPath;
  final String semanticLabel;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: .96, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Image.asset(
        assetPath,
        key: ValueKey('mascot:$assetPath'),
        fit: BoxFit.contain,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        cacheWidth: 620,
        semanticLabel: semanticLabel,
        gaplessPlayback: true,
      ),
    );
  }
}
