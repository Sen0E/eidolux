import 'package:flutter/widgets.dart';

/// Converts normalized coordinates between the 16:9 projection surface and
/// the app's preview canvas while preserving physical distances from center.
abstract final class DrumCoordinateMapper {
  static const projectionAspectRatio = 16 / 9;

  static Offset projectionToCanvas(
    Offset point, {
    double canvasAspectRatio = 1,
  }) {
    final horizontalScale = projectionAspectRatio / canvasAspectRatio;
    return Offset(.5 + (point.dx - .5) * horizontalScale, point.dy);
  }

  static Offset canvasToProjection(
    Offset point, {
    double canvasAspectRatio = 1,
  }) {
    final horizontalScale = projectionAspectRatio / canvasAspectRatio;
    return Offset(.5 + (point.dx - .5) / horizontalScale, point.dy);
  }
}
