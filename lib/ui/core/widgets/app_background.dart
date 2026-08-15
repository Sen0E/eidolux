import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({
    super.key,
    required this.child,
    this.assetPath,
    this.imageAlignment = Alignment.topCenter,
  });

  final Widget child;
  final String? assetPath;
  final Alignment imageAlignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final decodedWidth = (constraints.maxWidth * dpr).round().clamp(
          360,
          1024,
        );
        return ColoredBox(
          color: AppColors.paper,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (assetPath case final path?)
                IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 360),
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      fit: StackFit.expand,
                      children: [...previousChildren, ?currentChild],
                    ),
                    child: SizedBox.expand(
                      key: ValueKey('sceneBackground:$path'),
                      child: Image.asset(
                        path,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        alignment: imageAlignment,
                        filterQuality: FilterQuality.medium,
                        cacheWidth: decodedWidth,
                        gaplessPlayback: true,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                )
              else
                const IgnorePointer(
                  child: CustomPaint(painter: _InkLandscapePainter()),
                ),
              IgnorePointer(
                child: ColoredBox(
                  color: AppColors.paper.withValues(alpha: .12),
                ),
              ),
              child,
            ],
          ),
        );
      },
    );
  }
}

class _InkLandscapePainter extends CustomPainter {
  const _InkLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final mist = Paint()..color = AppColors.jadeSoft.withValues(alpha: .075);
    final line = Paint()
      ..color = AppColors.jadeDark.withValues(alpha: .08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final mountain = Path()
      ..moveTo(0, size.height * .82)
      ..quadraticBezierTo(
        size.width * .16,
        size.height * .67,
        size.width * .31,
        size.height * .83,
      )
      ..quadraticBezierTo(
        size.width * .47,
        size.height * .70,
        size.width * .62,
        size.height * .86,
      )
      ..quadraticBezierTo(
        size.width * .82,
        size.height * .72,
        size.width,
        size.height * .81,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(mountain, mist);
    canvas.drawPath(mountain, line);

    final branch = Path()
      ..moveTo(size.width, 18)
      ..quadraticBezierTo(size.width * .88, 45, size.width * .78, 105);
    canvas.drawPath(branch, line..strokeWidth = 2);
    for (var i = 0; i < 7; i++) {
      final t = i / 7;
      final x = size.width * (1 - .22 * t);
      final y = 18 + 88 * t;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(-.5 + i * .12);
      canvas.drawOval(
        const Rect.fromLTWH(-3, -1, 22, 7),
        mist..color = AppColors.jade.withValues(alpha: .10),
      );
      canvas.restore();
    }

    final cloudPaint = Paint()
      ..color = AppColors.gold.withValues(alpha: .12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final center = Offset(18 + i * 42, 92 + i * 18);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 18 + i * 2),
        math.pi,
        math.pi,
        false,
        cloudPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
