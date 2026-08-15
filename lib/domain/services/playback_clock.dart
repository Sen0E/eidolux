import '../models/playback.dart';

typedef MonotonicNow = double Function();

class PlaybackClock {
  PlaybackClock({MonotonicNow? now}) {
    if (now != null) {
      _now = now;
    } else {
      _stopwatch.start();
      _now = () => _stopwatch.elapsedMicroseconds / 1000;
    }
  }

  final Stopwatch _stopwatch = Stopwatch();
  late final MonotonicNow _now;
  final List<_ClockSample> _samples = [];
  PlaybackSnapshot? _playback;
  double _playbackReceivedAtMs = 0;
  bool _serverAnchored = false;
  double? _offsetMs;

  double get nowMs => _now();
  double? get offsetMs => _offsetMs;

  void resetConnection() {
    _samples.clear();
    _offsetMs = null;
  }

  void capturePlayback(
    PlaybackSnapshot playback, {
    bool serverAnchored = true,
  }) {
    _playback = playback;
    _playbackReceivedAtMs = nowMs;
    _serverAnchored = serverAnchored;
  }

  void recordPong({
    required double sentClientMs,
    required double receivedClientMs,
    required double serverTimeMs,
  }) {
    final roundTripMs = receivedClientMs - sentClientMs;
    if (!roundTripMs.isFinite || roundTripMs < 0 || roundTripMs > 6000) {
      return;
    }
    final offset = serverTimeMs - (sentClientMs + roundTripMs / 2);
    if (!offset.isFinite) return;
    _samples.add(_ClockSample(roundTripMs: roundTripMs, offsetMs: offset));
    if (_samples.length > 5) _samples.removeAt(0);

    final byLatency = List.of(_samples)
      ..sort((a, b) => a.roundTripMs.compareTo(b.roundTripMs));
    final preferred = byLatency.take((byLatency.length + 1) ~/ 2).toList()
      ..sort((a, b) => a.offsetMs.compareTo(b.offsetMs));
    final middle = preferred.length ~/ 2;
    _offsetMs = preferred.length.isOdd
        ? preferred[middle].offsetMs
        : (preferred[middle - 1].offsetMs + preferred[middle].offsetMs) / 2;
  }

  double estimatedPositionMs() {
    final playback = _playback;
    if (playback == null) return 0;
    if (playback.status != PlaybackStatus.playing) {
      return playback.positionMs.clamp(0, playback.durationMs.toDouble());
    }
    final offset = _offsetMs;
    final position = offset == null || !_serverAnchored
        ? playback.positionMs + (nowMs - _playbackReceivedAtMs) * playback.speed
        : playback.anchorPositionMs +
              (nowMs + offset - playback.anchorClockMs) * playback.speed;
    return position.clamp(0, playback.durationMs.toDouble());
  }
}

class _ClockSample {
  const _ClockSample({required this.roundTripMs, required this.offsetMs});

  final double roundTripMs;
  final double offsetMs;
}
