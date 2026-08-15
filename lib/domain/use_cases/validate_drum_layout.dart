import '../models/drum_layout.dart';

enum LayoutValidationCode {
  unsupportedSchema,
  invalidRevision,
  invalidPadCount,
  duplicateNoteKey,
  invalidNoteKey,
  invalidPosition,
  invalidRadius,
  padOutsideCanvas,
  invalidColor,
  invalidLabel,
  invalidOctaveLabel,
  invalidAudioAsset,
}

class LayoutValidationIssue {
  const LayoutValidationIssue(this.code, {this.padId});

  final LayoutValidationCode code;
  final String? padId;
}

abstract final class DrumLayoutValidator {
  static final _noteKeyPattern = RegExp(r'^(low|mid|high)_[1-7](_center)?$');
  static final _colorPattern = RegExp(r'^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$');

  static List<LayoutValidationIssue> validate(DrumLayout layout) {
    final issues = <LayoutValidationIssue>[];
    if (layout.schemaVersion != 1) {
      issues.add(
        const LayoutValidationIssue(LayoutValidationCode.unsupportedSchema),
      );
    }
    if (layout.revision < 1) {
      issues.add(
        const LayoutValidationIssue(LayoutValidationCode.invalidRevision),
      );
    }
    if (layout.pads.isEmpty || layout.pads.length > 64) {
      issues.add(
        const LayoutValidationIssue(LayoutValidationCode.invalidPadCount),
      );
    }

    final keys = <String>{};
    for (final pad in layout.pads) {
      if (!keys.add(pad.noteKey)) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.duplicateNoteKey,
            padId: pad.noteKey,
          ),
        );
      }
      if (!_noteKeyPattern.hasMatch(pad.noteKey)) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.invalidNoteKey,
            padId: pad.noteKey,
          ),
        );
      }
      if (!pad.x.isFinite ||
          !pad.y.isFinite ||
          pad.x < 0 ||
          pad.x > 1 ||
          pad.y < 0 ||
          pad.y > 1) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.invalidPosition,
            padId: pad.noteKey,
          ),
        );
      }
      if (!pad.radius.isFinite || pad.radius <= 0 || pad.radius > .25) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.invalidRadius,
            padId: pad.noteKey,
          ),
        );
      } else if (pad.x - pad.radius < 0 ||
          pad.x + pad.radius > 1 ||
          pad.y - pad.radius < 0 ||
          pad.y + pad.radius > 1) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.padOutsideCanvas,
            padId: pad.noteKey,
          ),
        );
      }
      if (!_colorPattern.hasMatch(pad.colorHex)) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.invalidColor,
            padId: pad.noteKey,
          ),
        );
      }
      if (pad.label.isEmpty || pad.label.length > 16) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.invalidLabel,
            padId: pad.noteKey,
          ),
        );
      }
      if (pad.octaveLabel.isEmpty || pad.octaveLabel.length > 8) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.invalidOctaveLabel,
            padId: pad.noteKey,
          ),
        );
      }
      if (pad.audioAsset.isEmpty || pad.audioAsset.length > 128) {
        issues.add(
          LayoutValidationIssue(
            LayoutValidationCode.invalidAudioAsset,
            padId: pad.noteKey,
          ),
        );
      }
    }
    return List.unmodifiable(issues);
  }
}
