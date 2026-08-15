import 'dart:async';

import '../../domain/models/realtime_event.dart';
import '../../domain/repositories/realtime_repository.dart';
import '../../domain/services/playback_clock.dart';
import '../models/realtime_event_dto.dart';
import '../services/projection_socket_service.dart';

class RealtimeRepositoryImpl implements RealtimeRepository {
  RealtimeRepositoryImpl(this._socketService) {
    _messageSubscription = _socketService.messages.listen(_onMessage);
    _statusSubscription = _socketService.statuses.listen((status) {
      if (status == RealtimeConnectionStatus.connected) {
        _lastSequence = 0;
        playbackClock.resetConnection();
      }
      _statuses.add(status);
    });
  }

  final ProjectionSocketClient _socketService;
  final _events = StreamController<RealtimeEvent>.broadcast();
  final _statuses = StreamController<RealtimeConnectionStatus>.broadcast();
  late final StreamSubscription<String> _messageSubscription;
  late final StreamSubscription<RealtimeConnectionStatus> _statusSubscription;
  int _lastSequence = 0;

  @override
  Stream<RealtimeConnectionStatus> get connectionStates => _statuses.stream;

  @override
  Stream<RealtimeEvent> get events => _events.stream;

  @override
  PlaybackClock get playbackClock => _socketService.playbackClock;

  @override
  Future<void> connect(String endpoint) async {
    _lastSequence = 0;
    playbackClock.resetConnection();
    await _socketService.connect(endpoint);
  }

  void _onMessage(String message) {
    try {
      final receivedClientMs = playbackClock.nowMs;
      final dto = RealtimeEventDto.fromMessage(message);
      if (dto.sequence <= _lastSequence) return;
      _lastSequence = dto.sequence;
      final event = dto.toDomain();
      if (event is RealtimeClockPongEvent) {
        playbackClock.recordPong(
          sentClientMs: event.clientTimeMs,
          receivedClientMs: receivedClientMs,
          serverTimeMs: event.serverTimeMs,
        );
      }
      if (event != null) _events.add(event);
    } on FormatException {
      return;
    }
  }

  @override
  Future<void> disconnect() {
    playbackClock.resetConnection();
    return _socketService.disconnect();
  }

  @override
  Future<void> dispose() async {
    await _messageSubscription.cancel();
    await _statusSubscription.cancel();
    await _socketService.dispose();
    await _events.close();
    await _statuses.close();
  }
}
