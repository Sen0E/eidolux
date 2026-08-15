class EndingAnimationSettings {
  const EndingAnimationSettings({required this.style});

  final String style;
}

class ProjectionVisualSettings {
  const ProjectionVisualSettings({
    required this.showPerformanceInfo,
    required this.approachRingWidth,
    required this.approachRingOpacity,
    required this.lowPadScale,
    required this.midPadScale,
    required this.highPadScale,
    required this.centerPadScale,
  });

  final bool showPerformanceInfo;
  final double approachRingWidth;
  final double approachRingOpacity;
  final double lowPadScale;
  final double midPadScale;
  final double highPadScale;
  final double centerPadScale;

  ProjectionVisualSettings copyWith({
    bool? showPerformanceInfo,
    double? approachRingWidth,
    double? approachRingOpacity,
    double? lowPadScale,
    double? midPadScale,
    double? highPadScale,
    double? centerPadScale,
  }) {
    return ProjectionVisualSettings(
      showPerformanceInfo: showPerformanceInfo ?? this.showPerformanceInfo,
      approachRingWidth: approachRingWidth ?? this.approachRingWidth,
      approachRingOpacity: approachRingOpacity ?? this.approachRingOpacity,
      lowPadScale: lowPadScale ?? this.lowPadScale,
      midPadScale: midPadScale ?? this.midPadScale,
      highPadScale: highPadScale ?? this.highPadScale,
      centerPadScale: centerPadScale ?? this.centerPadScale,
    );
  }
}
