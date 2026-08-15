import 'package:eidolux/domain/models/drum_layout.dart';
import 'package:eidolux/domain/use_cases/validate_drum_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DrumLayoutValidator', () {
    test('接受符合 API 约束的布局', () {
      final issues = DrumLayoutValidator.validate(
        DrumLayout(schemaVersion: 1, revision: 1, pads: [_pad('mid_1')]),
      );

      expect(issues, isEmpty);
    });

    test('识别重复音名和超出画布的鼓面', () {
      final issues = DrumLayoutValidator.validate(
        DrumLayout(
          schemaVersion: 1,
          revision: 1,
          pads: [_pad('mid_1', x: .04, radius: .08), _pad('mid_1')],
        ),
      );

      expect(
        issues.map((issue) => issue.code),
        containsAll([
          LayoutValidationCode.duplicateNoteKey,
          LayoutValidationCode.padOutsideCanvas,
        ]),
      );
    });

    test('识别协议不允许的音名与颜色', () {
      final issues = DrumLayoutValidator.validate(
        _layoutWith(_pad('server_pad', colorHex: 'blue')),
      );

      expect(
        issues.map((issue) => issue.code),
        containsAll([
          LayoutValidationCode.invalidNoteKey,
          LayoutValidationCode.invalidColor,
        ]),
      );
    });
  });
}

DrumLayout _layoutWith(LayoutPad pad) {
  return DrumLayout(schemaVersion: 1, revision: 1, pads: [pad]);
}

LayoutPad _pad(
  String noteKey, {
  double x = .5,
  double radius = .08,
  String colorHex = '#45A3FF',
}) {
  return LayoutPad(
    noteKey: noteKey,
    x: x,
    y: .5,
    radius: radius,
    colorHex: colorHex,
    label: '1',
    octaveLabel: 'M',
    audioAsset: 'mid_1.wav',
  );
}
