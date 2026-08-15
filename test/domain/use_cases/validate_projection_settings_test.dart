import 'package:eidolux/domain/models/projection_settings.dart';
import 'package:eidolux/domain/use_cases/validate_projection_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProjectionSettingsValidator', () {
    test('接受完整合法设置', () {
      expect(
        ProjectionSettingsValidator.validate(
          endingAnimation: 'calm',
          visuals: _visuals(),
        ),
        isNull,
      );
    });

    test('拒绝越界倍率', () {
      expect(
        ProjectionSettingsValidator.validate(
          endingAnimation: 'calm',
          visuals: _visuals(lowPadScale: 2.1),
        ),
        contains('0.5×–2.0×'),
      );
    });
  });
}

ProjectionVisualSettings _visuals({double lowPadScale = 1}) {
  return ProjectionVisualSettings(
    showPerformanceInfo: false,
    approachRingWidth: 14,
    approachRingOpacity: .22,
    lowPadScale: lowPadScale,
    midPadScale: 1,
    highPadScale: 1,
    centerPadScale: 1,
  );
}
