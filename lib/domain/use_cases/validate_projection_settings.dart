import '../models/projection_settings.dart';

abstract final class ProjectionSettingsValidator {
  static String? validate({
    required String endingAnimation,
    required ProjectionVisualSettings visuals,
  }) {
    if (!const {'calm', 'spectacular'}.contains(endingAnimation)) {
      return '结束动画选项无效';
    }
    if (!_within(visuals.approachRingWidth, 2, 40)) {
      return '接近环宽度必须在 2–40 px 之间';
    }
    if (!_within(visuals.approachRingOpacity, .05, 1)) {
      return '接近环透明度必须在 5%–100% 之间';
    }
    final scales = [
      visuals.lowPadScale,
      visuals.midPadScale,
      visuals.highPadScale,
      visuals.centerPadScale,
    ];
    if (scales.any((value) => !_within(value, .5, 2))) {
      return '鼓面尺寸倍率必须在 0.5×–2.0× 之间';
    }
    return null;
  }

  static bool _within(double value, double min, double max) =>
      value.isFinite && value >= min && value <= max;
}
