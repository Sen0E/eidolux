import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../theme/app_colors.dart';
import 'drum_coordinate_mapper.dart';

Offset _padCenter(LayoutPad pad, Size size) {
  final normalized = DrumCoordinateMapper.projectionToCanvas(
    Offset(pad.x, pad.y),
    canvasAspectRatio: size.width / size.height,
  );
  return Offset(normalized.dx * size.width, normalized.dy * size.height);
}

double _padScale(
  LayoutPad pad, {
  required double lowPadScale,
  required double midPadScale,
  required double highPadScale,
  required double centerPadScale,
}) {
  if (pad.noteKey.endsWith('_center')) return centerPadScale;
  if (pad.noteKey.startsWith('low_')) return lowPadScale;
  if (pad.noteKey.startsWith('high_')) return highPadScale;
  return midPadScale;
}

class DrumLayoutCanvas extends StatefulWidget {
  const DrumLayoutCanvas({
    super.key,
    required this.pads,
    this.selectedPadId,
    this.editable = false,
    this.onPadSelected,
    this.onPadMoved,
    this.lowPadScale = 1,
    this.midPadScale = 1,
    this.highPadScale = 1,
    this.centerPadScale = 1,
  });

  final List<LayoutPad> pads;
  final String? selectedPadId;
  final bool editable;
  final ValueChanged<String>? onPadSelected;
  final void Function(String id, double x, double y)? onPadMoved;
  final double lowPadScale;
  final double midPadScale;
  final double highPadScale;
  final double centerPadScale;

  @override
  State<DrumLayoutCanvas> createState() => _DrumLayoutCanvasState();
}

class _DrumLayoutCanvasState extends State<DrumLayoutCanvas>
    with SingleTickerProviderStateMixin {
  String? _activeDragPadId;
  late final AnimationController _selectionAnimation;

  @override
  void initState() {
    super.initState();
    _selectionAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant DrumLayoutCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedPadId != widget.selectedPadId &&
        widget.selectedPadId != null) {
      _selectionAnimation.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _selectionAnimation.dispose();
    super.dispose();
  }

  void _selectPad(LayoutPad pad) {
    _selectionAnimation.forward(from: 0);
    widget.onPadSelected?.call(pad.id);
  }

  LayoutPad? _hitPad(Offset position, Size size) {
    for (final pad in widget.pads.reversed) {
      final center = _padCenter(pad, size);
      final radius =
          pad.radius *
          math.min(size.width, size.height) *
          _padScale(
            pad,
            lowPadScale: widget.lowPadScale,
            midPadScale: widget.midPadScale,
            highPadScale: widget.highPadScale,
            centerPadScale: widget.centerPadScale,
          );
      final hitRadius = math.max(radius * 1.2, 24);
      if ((position - center).distance <= hitRadius) return pad;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return Semantics(
            label: widget.editable ? '可编辑鼓面布局' : '鼓面布局预览',
            value: '${widget.pads.length} 音空灵鼓',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                final pad = _hitPad(details.localPosition, size);
                if (pad != null) _selectPad(pad);
              },
              onPanStart: widget.editable
                  ? (details) {
                      final pad = _hitPad(details.localPosition, size);
                      _activeDragPadId = pad?.id;
                      if (pad != null) _selectPad(pad);
                    }
                  : null,
              onPanUpdate: widget.editable
                  ? (details) {
                      final selected = _activeDragPadId;
                      if (selected != null) {
                        final canvasPoint = Offset(
                          details.localPosition.dx / size.width,
                          details.localPosition.dy / size.height,
                        );
                        final projectionPoint =
                            DrumCoordinateMapper.canvasToProjection(
                              canvasPoint,
                              canvasAspectRatio: size.width / size.height,
                            );
                        widget.onPadMoved?.call(
                          selected,
                          projectionPoint.dx,
                          projectionPoint.dy,
                        );
                      }
                    }
                  : null,
              onPanEnd: widget.editable ? (_) => _activeDragPadId = null : null,
              onPanCancel: widget.editable
                  ? () => _activeDragPadId = null
                  : null,
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const Key('drumSurface'),
                  painter: _DrumPainter(
                    pads: widget.pads,
                    selectedPadId: widget.selectedPadId,
                    editable: widget.editable,
                    lowPadScale: widget.lowPadScale,
                    midPadScale: widget.midPadScale,
                    highPadScale: widget.highPadScale,
                    centerPadScale: widget.centerPadScale,
                    selectionAnimation: _selectionAnimation,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DrumPainter extends CustomPainter {
  const _DrumPainter({
    required this.pads,
    required this.selectedPadId,
    required this.editable,
    required this.lowPadScale,
    required this.midPadScale,
    required this.highPadScale,
    required this.centerPadScale,
    required this.selectionAnimation,
  }) : super(repaint: selectionAnimation);

  final List<LayoutPad> pads;
  final String? selectedPadId;
  final bool editable;
  final double lowPadScale;
  final double midPadScale;
  final double highPadScale;
  final double centerPadScale;
  final Animation<double> selectionAnimation;

  Color _lighter(Color color, double amount) =>
      Color.lerp(color, AppColors.white, amount)!;

  Color _darker(Color color, double amount) =>
      Color.lerp(color, const Color(0xFF10271F), amount)!;

  @override
  void paint(Canvas canvas, Size size) {
    final shortest = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = shortest * .468;
    final bodyRadius = shortest * .438;
    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final bodyRect = Rect.fromCircle(center: center, radius: bodyRadius);

    // 柔和投影和多层外沿让鼓体从背景中自然浮起。
    canvas.drawShadow(
      Path()..addOval(outerRect),
      const Color(0x68142923),
      shortest * .026,
      false,
    );
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..shader = const SweepGradient(
          colors: [
            Color(0xFF173A30),
            Color(0xFF527968),
            Color(0xFF1E493B),
            Color(0xFF173A30),
          ],
          stops: [0, .28, .66, 1],
        ).createShader(outerRect),
    );
    canvas.drawCircle(
      center,
      shortest * .455,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = shortest * .012
        ..color = const Color(0xFF102B23).withValues(alpha: .72),
    );
    canvas.drawCircle(
      center,
      shortest * .449,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, shortest * .004)
        ..color = AppColors.gold.withValues(alpha: .72),
    );

    canvas.drawCircle(
      center,
      bodyRadius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.32, -.38),
          radius: 1.08,
          colors: [Color(0xFF567B6B), Color(0xFF315E50), Color(0xFF193D32)],
          stops: [0, .55, 1],
        ).createShader(bodyRect),
    );
    canvas.drawCircle(
      center,
      bodyRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, shortest * .005)
        ..color = AppColors.white.withValues(alpha: .16),
    );

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.7, shortest * .0022)
      ..color = AppColors.white.withValues(alpha: .065);
    for (final factor in [.18, .27, .35, .405]) {
      canvas.drawCircle(center, shortest * factor, ringPaint);
    }

    // 少量同心拉丝和高光，保持投影界面清晰而不显得花哨。
    for (var index = 0; index < 9; index++) {
      final radius = shortest * (.205 + index * .024);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        math.pi * 1.08,
        math.pi * .46,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(.5, shortest * .0015)
          ..color = AppColors.white.withValues(alpha: .025),
      );
    }
    canvas.drawArc(
      bodyRect.deflate(shortest * .012),
      math.pi * 1.08,
      math.pi * .56,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = shortest * .012
        ..color = AppColors.white.withValues(alpha: .07),
    );

    if (editable) {
      final guide = Paint()
        ..color = AppColors.gold.withValues(alpha: .13)
        ..strokeWidth = 1;
      final guideRadius = shortest * .405;
      canvas.drawLine(
        center.translate(0, -guideRadius),
        center.translate(0, guideRadius),
        guide,
      );
      canvas.drawLine(
        center.translate(-guideRadius, 0),
        center.translate(guideRadius, 0),
        guide,
      );
    }

    for (final pad in pads) {
      final padCenter = _padCenter(pad, size);
      final radius =
          pad.radius *
          shortest *
          _padScale(
            pad,
            lowPadScale: lowPadScale,
            midPadScale: midPadScale,
            highPadScale: highPadScale,
            centerPadScale: centerPadScale,
          );
      final selected = pad.id == selectedPadId;
      final isCenter = pad.noteKey.endsWith('_center');
      final color = Color(pad.colorValue);
      final padRect = Rect.fromCircle(center: padCenter, radius: radius);

      if (selected) {
        canvas.drawCircle(
          padCenter,
          radius + math.max(4, shortest * .012),
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    AppColors.gold.withValues(alpha: .28),
                    AppColors.gold.withValues(alpha: 0),
                  ],
                ).createShader(
                  Rect.fromCircle(
                    center: padCenter,
                    radius: radius + shortest * .024,
                  ),
                ),
        );
        final progress = Curves.easeOut.transform(selectionAnimation.value);
        if (progress < 1) {
          canvas.drawCircle(
            padCenter,
            radius + shortest * (.012 + .032 * progress),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1.2, shortest * .005 * (1 - progress))
              ..color = AppColors.gold.withValues(alpha: .68 * (1 - progress)),
          );
        }
      }

      // 音位下沿阴影、金属包边与釉面渐变共同形成内凹触感。
      canvas.drawCircle(
        padCenter.translate(0, math.max(2, radius * .09)),
        radius + math.max(1, radius * .035),
        Paint()..color = const Color(0xFF081A15).withValues(alpha: .42),
      );
      canvas.drawCircle(
        padCenter,
        radius + (isCenter ? math.max(3, shortest * .009) : 1),
        Paint()
          ..color = isCenter
              ? AppColors.gold.withValues(alpha: .82)
              : _darker(color, .48),
      );
      canvas.drawCircle(
        padCenter,
        radius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.36, -.42),
            radius: 1.15,
            colors: [_lighter(color, .34), color, _darker(color, .34)],
            stops: const [0, .58, 1],
          ).createShader(padRect),
      );
      canvas.drawCircle(
        padCenter,
        radius * .82,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(.7, radius * .035)
          ..color = AppColors.white.withValues(alpha: .11),
      );
      canvas.drawArc(
        padRect.deflate(math.max(1.5, radius * .07)),
        math.pi * 1.12,
        math.pi * .62,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(1, radius * .055)
          ..color = AppColors.white.withValues(alpha: .2),
      );
      canvas.drawCircle(
        padCenter,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? math.max(2, radius * .075) : 1
          ..color = selected
              ? AppColors.gold
              : AppColors.white.withValues(alpha: .3),
      );

      final labelPainter = TextPainter(
        text: TextSpan(
          text: pad.label,
          style: TextStyle(
            color: AppColors.white.withValues(alpha: .96),
            fontSize: math.max(8, radius * (pad.label.length > 1 ? .48 : .58)),
            fontWeight: FontWeight.w800,
            height: 1,
            shadows: const [
              Shadow(
                color: Color(0x66000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      labelPainter.paint(
        canvas,
        padCenter - Offset(labelPainter.width / 2, labelPainter.height * .72),
      );

      final octavePainter = TextPainter(
        text: TextSpan(
          text: pad.octaveLabel,
          style: TextStyle(
            color: AppColors.white.withValues(alpha: .76),
            fontSize: math.max(6.5, radius * .24),
            fontWeight: FontWeight.w700,
            height: 1,
            letterSpacing: .5,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      final octaveCenter = padCenter.translate(0, radius * .33);
      final octaveRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: octaveCenter,
          width: octavePainter.width + math.max(6, radius * .24),
          height: octavePainter.height + math.max(2, radius * .08),
        ),
        Radius.circular(radius),
      );
      canvas.drawRRect(
        octaveRect,
        Paint()..color = _darker(color, .5).withValues(alpha: .46),
      );
      octavePainter.paint(
        canvas,
        octaveCenter -
            Offset(octavePainter.width / 2, octavePainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DrumPainter oldDelegate) =>
      oldDelegate.pads != pads ||
      oldDelegate.selectedPadId != selectedPadId ||
      oldDelegate.editable != editable ||
      oldDelegate.lowPadScale != lowPadScale ||
      oldDelegate.midPadScale != midPadScale ||
      oldDelegate.highPadScale != highPadScale ||
      oldDelegate.centerPadScale != centerPadScale;
}
