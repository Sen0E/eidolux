import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AssetPlaceholderType { background, cover, mascot, decoration }

class AssetPlaceholder extends StatelessWidget {
  const AssetPlaceholder({
    super.key,
    required this.type,
    this.aspectRatio = 1,
    this.label,
  });

  final AssetPlaceholderType type;
  final double aspectRatio;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          type == AssetPlaceholderType.cover ? 12 : 22,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.paperElevated, AppColors.jadeMist],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _PlaceholderPainter(type)),
              if (kDebugMode && label != null)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      label!,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(fontSize: 11),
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

class _PlaceholderPainter extends CustomPainter {
  const _PlaceholderPainter(this.type);

  final AssetPlaceholderType type;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = AppColors.jade.withValues(alpha: .20);
    final soft = Paint()..color = AppColors.gold.withValues(alpha: .17);
    final stroke = Paint()
      ..color = AppColors.jadeDark.withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    if (type == AssetPlaceholderType.mascot) {
      final center = Offset(size.width * .5, size.height * .48);
      canvas.drawCircle(center, size.shortestSide * .23, ink);
      canvas.drawCircle(
        center,
        size.shortestSide * .18,
        Paint()..color = AppColors.ink.withValues(alpha: .65),
      );
      final ear = Path()
        ..moveTo(center.dx - 42, center.dy - 23)
        ..lineTo(center.dx - 30, center.dy - 58)
        ..lineTo(center.dx - 12, center.dy - 36)
        ..close();
      canvas.drawPath(ear, ink);
      canvas.drawPath(Path()..addPath(ear, Offset(size.width * .22, 0)), ink);
      canvas.drawArc(
        Rect.fromCenter(
          center: center.translate(-22, 0),
          width: 15,
          height: 12,
        ),
        0,
        3.14,
        false,
        Paint()
          ..color = AppColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawArc(
        Rect.fromCenter(center: center.translate(22, 0), width: 15, height: 12),
        0,
        3.14,
        false,
        Paint()
          ..color = AppColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(center.translate(0, 18), 3, soft);
    } else {
      final mountain = Path()
        ..moveTo(0, size.height * .82)
        ..quadraticBezierTo(
          size.width * .25,
          size.height * .30,
          size.width * .48,
          size.height * .80,
        )
        ..quadraticBezierTo(
          size.width * .70,
          size.height * .42,
          size.width,
          size.height * .78,
        )
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(mountain, ink);
      canvas.drawPath(mountain, stroke);
      canvas.drawCircle(
        Offset(size.width * .72, size.height * .26),
        size.shortestSide * .09,
        soft,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PlaceholderPainter oldDelegate) =>
      oldDelegate.type != type;
}
