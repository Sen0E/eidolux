import 'package:eidolux/domain/models/playback.dart';
import 'package:eidolux/domain/services/playback_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PlaybackClock', () {
    test('没有 pong 样本时从收到快照的本地时刻平滑推进', () {
      var now = 1000.0;
      final clock = PlaybackClock(now: () => now);
      clock.capturePlayback(_playingPlayback());

      now = 1250;

      expect(clock.estimatedPositionMs(), 2250);
    });

    test('用 ping/pong offset 和服务端 anchor 估算播放位置', () {
      var now = 1000.0;
      final clock = PlaybackClock(now: () => now);
      clock.recordPong(
        sentClientMs: 900,
        receivedClientMs: 1000,
        serverTimeMs: 1950,
      );
      clock.capturePlayback(_playingPlayback(anchorClockMs: 2000));

      now = 1300;

      expect(clock.offsetMs, 1000);
      expect(clock.estimatedPositionMs(), 2300);
    });

    test('忽略负 RTT 与过高 RTT 样本', () {
      final clock = PlaybackClock(now: () => 0);

      clock.recordPong(
        sentClientMs: 100,
        receivedClientMs: 99,
        serverTimeMs: 100,
      );
      clock.recordPong(
        sentClientMs: 0,
        receivedClientMs: 7000,
        serverTimeMs: 7000,
      );

      expect(clock.offsetMs, isNull);
    });
  });
}

PlaybackSnapshot _playingPlayback({double anchorClockMs = 1000}) {
  return PlaybackSnapshot(
    status: PlaybackStatus.playing,
    scoreId: 'score-a',
    durationMs: 10000,
    positionMs: 2000,
    anchorPositionMs: 2000,
    anchorClockMs: anchorClockMs,
    speed: 1,
  );
}
