import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../domain/models/realtime_event.dart';
import '../../domain/services/playback_clock.dart';
import 'drum_next_api_service.dart';

typedef WebSocketChannelFactory = WebSocketChannel Function(Uri uri);

abstract interface class ProjectionSocketClient {
  Stream<String> get messages;
  Stream<RealtimeConnectionStatus> get statuses;
  PlaybackClock get playbackClock;

  Future<void> connect(String endpoint);
  Future<void> disconnect();
  Future<void> dispose();
}

class ProjectionSocketService implements ProjectionSocketClient {
  ProjectionSocketService({
    WebSocketChannelFactory? channelFactory,
    this.connectTimeout = const Duration(seconds: 8),
    this.pingInterval = const Duration(seconds: 2),
    this.pongTimeout = const Duration(seconds: 6),
    List<Duration>? reconnectDelays,
    PlaybackClock? playbackClock,
  }) : _channelFactory = channelFactory ?? WebSocketChannel.connect,
       _playbackClock = playbackClock ?? PlaybackClock(),
       _reconnectDelays =
           reconnectDelays ??
           const [
             Duration.zero,
             Duration(seconds: 1),
             Duration(seconds: 2),
             Duration(seconds: 4),
             Duration(seconds: 8),
             Duration(seconds: 15),
           ];

  final WebSocketChannelFactory _channelFactory;
  final Duration connectTimeout;
  final Duration pingInterval;
  final Duration pongTimeout;
  final List<Duration> _reconnectDelays;
  final PlaybackClock _playbackClock;
  final _messages = StreamController<String>.broadcast();
  final _statuses = StreamController<RealtimeConnectionStatus>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _subscription;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  Uri? _socketUri;
  bool _manualDisconnect = true;
  int _generation = 0;
  int _reconnectAttempt = 0;
  double _lastPongAtMs = 0;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Stream<RealtimeConnectionStatus> get statuses => _statuses.stream;

  @override
  PlaybackClock get playbackClock => _playbackClock;

  @override
  Future<void> connect(String endpoint) async {
    await disconnect();
    final origin = normalizeEndpoint(endpoint);
    _socketUri = origin.replace(
      scheme: origin.scheme == 'https' ? 'wss' : 'ws',
      path: '/ws/v1/projection',
    );
    _manualDisconnect = false;
    _reconnectAttempt = 0;
    final generation = ++_generation;
    await _open(generation, reconnecting: false);
  }

  Future<void> _open(int generation, {required bool reconnecting}) async {
    if (_manualDisconnect || generation != _generation || _socketUri == null) {
      return;
    }
    _statuses.add(
      reconnecting
          ? RealtimeConnectionStatus.reconnecting
          : RealtimeConnectionStatus.connecting,
    );
    try {
      await _subscription?.cancel();
      _subscription = null;
      await _channel?.sink.close();
      _channel = null;
      final channel = _channelFactory(_socketUri!);
      _channel = channel;
      await channel.ready.timeout(connectTimeout);
      if (_manualDisconnect || generation != _generation) {
        await channel.sink.close();
        return;
      }
      _reconnectAttempt = 0;
      _lastPongAtMs = _playbackClock.nowMs;
      _statuses.add(RealtimeConnectionStatus.connected);
      _subscription = channel.stream.listen(
        (message) {
          if (message is String) {
            if (_isClockPong(message)) {
              _lastPongAtMs = _playbackClock.nowMs;
            }
            _messages.add(message);
          }
        },
        onError: (_) => _handleClosed(generation),
        onDone: () => _handleClosed(generation),
        cancelOnError: true,
      );
      _startPing(channel, generation);
    } catch (_) {
      _handleClosed(generation);
    }
  }

  void _startPing(WebSocketChannel channel, int generation) {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(pingInterval, (_) {
      if (_manualDisconnect ||
          generation != _generation ||
          _channel != channel) {
        return;
      }
      if (_playbackClock.nowMs - _lastPongAtMs > pongTimeout.inMilliseconds) {
        _handleClosed(generation);
        unawaited(channel.sink.close());
        return;
      }
      try {
        channel.sink.add(
          jsonEncode({
            'type': 'clock.ping',
            'clientTimeMs': _playbackClock.nowMs,
          }),
        );
      } catch (_) {
        _handleClosed(generation);
      }
    });
  }

  bool _isClockPong(String message) {
    try {
      final decoded = jsonDecode(message);
      return decoded is Map && decoded['type'] == 'clock.pong';
    } on FormatException {
      return false;
    }
  }

  void _handleClosed(int generation) {
    if (_manualDisconnect ||
        generation != _generation ||
        _reconnectTimer != null) {
      return;
    }
    _pingTimer?.cancel();
    _pingTimer = null;
    _statuses.add(RealtimeConnectionStatus.reconnecting);
    final index = _reconnectAttempt
        .clamp(0, _reconnectDelays.length - 1)
        .toInt();
    final delay = _reconnectDelays[index];
    _reconnectAttempt++;
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      unawaited(_open(generation, reconnecting: true));
    });
  }

  @override
  Future<void> disconnect() async {
    _manualDisconnect = true;
    _generation++;
    _pingTimer?.cancel();
    _pingTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
    if (!_statuses.isClosed) {
      _statuses.add(RealtimeConnectionStatus.disconnected);
    }
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _messages.close();
    await _statuses.close();
  }
}
