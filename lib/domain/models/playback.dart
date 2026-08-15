enum PlaybackStatus { stopped, playing, paused }

class PlaybackSnapshot {
  const PlaybackSnapshot({
    required this.status,
    required this.scoreId,
    required this.durationMs,
    required this.positionMs,
    required this.anchorPositionMs,
    required this.anchorClockMs,
    required this.speed,
  });

  final PlaybackStatus status;
  final String scoreId;
  final int durationMs;
  final double positionMs;
  final double anchorPositionMs;
  final double anchorClockMs;
  final double speed;
}
