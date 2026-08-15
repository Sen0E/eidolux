import '../models/realtime_event.dart';
import '../services/playback_clock.dart';

abstract interface class RealtimeRepository {
  Stream<RealtimeConnectionStatus> get connectionStates;

  Stream<RealtimeEvent> get events;
  PlaybackClock get playbackClock;

  Future<void> connect(String endpoint);

  Future<void> disconnect();

  Future<void> dispose();
}
