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

class _DrumLayoutCanvasState extends State<DrumLayoutCanvas> {
  String? _activeDragPadId;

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
                if (pad != null) widget.onPadSelected?.call(pad.id);
              },
              onPanStart: widget.editable
                  ? (details) {
                      final pad = _hitPad(details.localPosition, size);
                      _activeDragPadId = pad?.id;
                      if (pad != null) widget.onPadSelected?.call(pad.id);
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
              child: CustomPaint(
                painter: _DrumPainter(
                  pads: widget.pads,
                  selectedPadId: widget.selectedPadId,
                  editable: widget.editable,
                  lowPadScale: widget.lowPadScale,
                  midPadScale: widget.midPadScale,
                  highPadScale: widget.highPadScale,
                  centerPadScale: widget.centerPadScale,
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
  });

  final List<LayoutPad> pads;
  final String? selectedPadId;
  final bool editable;
  final double lowPadScale;
  final double midPadScale;
  final double highPadScale;
  final double centerPadScale;

  @override
  void paint(Canvas canvas, Size size) {
    final shortest = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      shortest * .48,
      Paint()..color = AppColors.jadeDark.withValues(alpha: .95),
    );
    canvas.drawCircle(
      center,
      shortest * .45,
      Paint()..color = AppColors.jade.withValues(alpha: .38),
    );
    canvas.drawCircle(
      center,
      shortest * .44,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.gold.withValues(alpha: .55),
    );
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.white.withValues(alpha: .08);
    canvas.drawCircle(center, shortest * .25, ringPaint);
    canvas.drawCircle(center, shortest * .35, ringPaint);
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
      if (selected) {
        canvas.drawCircle(
          padCenter,
          radius + 7,
          Paint()..color = AppColors.gold.withValues(alpha: .28),
        );
      }
      canvas.drawCircle(
        padCenter.translate(0, 3),
        radius,
        Paint()..color = Colors.black.withValues(alpha: .18),
      );
      canvas.drawCircle(
        padCenter,
        radius,
        Paint()..color = Color(pad.colorValue),
      );
      canvas.drawCircle(
        padCenter,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 2.4 : 1
          ..color = selected
              ? AppColors.gold
              : AppColors.white.withValues(alpha: .38),
      );
      final textPainter = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: pad.label,
              style: TextStyle(
                color: AppColors.white.withValues(alpha: .94),
                fontSize: radius * (pad.label.length > 1 ? .48 : .58),
                fontWeight: FontWeight.w700,
                height: .9,
              ),
            ),
            TextSpan(
              text: '\n${pad.octaveLabel}',
              style: TextStyle(
                color: AppColors.white.withValues(alpha: .68),
                fontSize: radius * .30,
                fontWeight: FontWeight.w500,
                height: .9,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        padCenter - Offset(textPainter.width / 2, textPainter.height / 2),
      );
    }
    if (editable) {
      final guide = Paint()
        ..color = AppColors.white.withValues(alpha: .08)
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(center.dx, shortest * .08),
        Offset(center.dx, size.height - shortest * .08),
        guide,
      );
      canvas.drawLine(
        Offset(shortest * .08, center.dy),
        Offset(size.width - shortest * .08, center.dy),
        guide,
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
