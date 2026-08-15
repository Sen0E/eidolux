import 'device_health.dart';
import 'drum_layout.dart';
import 'playback.dart';
import 'projection_settings.dart';
import 'score_summary.dart';

class AppSnapshot {
  const AppSnapshot({
    required this.health,
    required this.playback,
    required this.scores,
    required this.layout,
    required this.endingAnimation,
    required this.projectionVisuals,
  });

  final DeviceHealth health;
  final PlaybackSnapshot playback;
  final List<ScoreSummary> scores;
  final DrumLayout layout;
  final EndingAnimationSettings endingAnimation;
  final ProjectionVisualSettings projectionVisuals;
}
