import 'dart:convert';

import 'package:eidolux/data/models/realtime_event_dto.dart';
import 'package:eidolux/domain/models/playback.dart';
import 'package:eidolux/domain/models/realtime_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('实时事件协议映射', () {
    test('解析 playback.snapshot 信封', () {
      final dto = RealtimeEventDto.fromMessage(
        jsonEncode({
          'protocolVersion': 1,
          'type': 'playback.snapshot',
          'sequence': 7,
          'serverTimeMs': 1234.5,
          'payload': {
            'status': 'playing',
            'scoreId': 'score-a',
            'durationMs': 10000,
            'positionMs': 1200,
            'anchorPositionMs': 1200,
            'anchorClockMs': 1234.5,
            'speed': 1.25,
          },
        }),
      );

      final event = dto.toDomain() as RealtimePlaybackEvent;
      expect(event.sequence, 7);
      expect(event.playback.status, PlaybackStatus.playing);
      expect(event.playback.speed, 1.25);
    });

    test('未知事件保持向前兼容并被忽略', () {
      final dto = RealtimeEventDto.fromMessage(
        jsonEncode({
          'protocolVersion': 1,
          'type': 'future.event',
          'sequence': 8,
          'serverTimeMs': 1300,
          'payload': <String, Object?>{},
        }),
      );

      expect(dto.toDomain(), isNull);
    });

    test('解析 notes.scheduled 前瞻窗口', () {
      final dto = RealtimeEventDto.fromMessage(
        jsonEncode({
          'protocolVersion': 1,
          'type': 'notes.scheduled',
          'sequence': 9,
          'serverTimeMs': 1400,
          'payload': {
            'scoreId': 'score-a',
            'windowStartMs': 1200,
            'windowEndMs': 5200,
            'notes': [
              {
                'id': 'note-1',
                'timeMs': 1800,
                'noteKey': 'mid_3',
                'velocity': .88,
              },
            ],
          },
        }),
      );

      final event = dto.toDomain() as RealtimeNotesScheduledEvent;
      expect(event.window.notes.single.noteKey, 'mid_3');
      expect(event.window.windowEndMs, 5200);
    });

    test('拒绝不支持的协议版本', () {
      expect(
        () => RealtimeEventDto.fromMessage(
          jsonEncode({
            'protocolVersion': 2,
            'type': 'clock.pong',
            'sequence': 1,
            'serverTimeMs': 1,
            'payload': {'clientTimeMs': 1},
          }),
        ),
        throwsFormatException,
      );
    });
  });
}
