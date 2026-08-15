import 'drum_layout.dart';
import 'playback.dart';
import 'projection_settings.dart';
import 'scheduled_notes.dart';

enum RealtimeConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

sealed class RealtimeEvent {
  const RealtimeEvent({required this.sequence, required this.serverTimeMs});

  final int sequence;
  final double serverTimeMs;
}

final class RealtimePlaybackEvent extends RealtimeEvent {
  const RealtimePlaybackEvent({
    required super.sequence,
    required super.serverTimeMs,
    required this.playback,
  });

  final PlaybackSnapshot playback;
}

final class RealtimeLayoutEvent extends RealtimeEvent {
  const RealtimeLayoutEvent({
    required super.sequence,
    required super.serverTimeMs,
    required this.layout,
  });

  final DrumLayout layout;
}

final class RealtimeEndingAnimationEvent extends RealtimeEvent {
  const RealtimeEndingAnimationEvent({
    required super.sequence,
    required super.serverTimeMs,
    required this.settings,
  });

  final EndingAnimationSettings settings;
}

final class RealtimeProjectionVisualsEvent extends RealtimeEvent {
  const RealtimeProjectionVisualsEvent({
    required super.sequence,
    required super.serverTimeMs,
    required this.settings,
  });

  final ProjectionVisualSettings settings;
}

final class RealtimeClockPongEvent extends RealtimeEvent {
  const RealtimeClockPongEvent({
    required super.sequence,
    required super.serverTimeMs,
    required this.clientTimeMs,
  });

  final double clientTimeMs;
}

final class RealtimeNotesScheduledEvent extends RealtimeEvent {
  const RealtimeNotesScheduledEvent({
    required super.sequence,
    required super.serverTimeMs,
    required this.window,
  });

  final ScheduledNotesWindow window;
}
