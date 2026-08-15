class LayoutPad {
  const LayoutPad({
    required this.noteKey,
    required this.x,
    required this.y,
    required this.radius,
    required this.colorHex,
    required this.label,
    required this.octaveLabel,
    required this.audioAsset,
  });

  final String noteKey;
  final double x;
  final double y;
  final double radius;
  final String colorHex;
  final String label;
  final String octaveLabel;
  final String audioAsset;

  String get id => noteKey;

  int get colorValue {
    final value = colorHex.replaceFirst('#', '');
    final parsed = int.tryParse(value, radix: 16);
    if (parsed == null) return 0xFF356B57;
    if (value.length == 6) return 0xFF000000 | parsed;
    if (value.length == 8) {
      final rgb = parsed >> 8;
      final alpha = parsed & 0xFF;
      return (alpha << 24) | rgb;
    }
    return 0xFF356B57;
  }

  LayoutPad copyWith({double? x, double? y, double? radius}) {
    return LayoutPad(
      noteKey: noteKey,
      x: x ?? this.x,
      y: y ?? this.y,
      radius: radius ?? this.radius,
      colorHex: colorHex,
      label: label,
      octaveLabel: octaveLabel,
      audioAsset: audioAsset,
    );
  }
}

class DrumLayout {
  const DrumLayout({
    required this.schemaVersion,
    required this.revision,
    required this.pads,
  });

  final int schemaVersion;
  final int revision;
  final List<LayoutPad> pads;

  DrumLayout copyWith({List<LayoutPad>? pads, int? revision}) {
    return DrumLayout(
      schemaVersion: schemaVersion,
      revision: revision ?? this.revision,
      pads: List.unmodifiable(pads ?? this.pads),
    );
  }
}
