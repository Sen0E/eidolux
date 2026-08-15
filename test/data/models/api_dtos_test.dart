import 'package:eidolux/data/models/api_dtos.dart';
import 'package:eidolux/domain/models/playback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('API DTO JSON 映射', () {
    test('解析真实 playback 响应', () {
      final dto = PlaybackSnapshotDto.fromJson(const {
        'status': 'stopped',
        'scoreId': '大鱼',
        'durationMs': 168154,
        'positionMs': 0.0,
        'anchorPositionMs': 0.0,
        'anchorClockMs': 53080.282467,
        'speed': 1.0,
      });

      final playback = dto.toDomain();
      expect(playback.status, PlaybackStatus.stopped);
      expect(playback.scoreId, '大鱼');
      expect(playback.durationMs, 168154);
    });

    test('未知播放状态转换为协议错误', () {
      expect(
        () => PlaybackSnapshotDto.fromJson(const {
          'status': 'finished',
          'scoreId': 'demo',
          'durationMs': 1,
          'positionMs': 0,
          'anchorPositionMs': 0,
          'anchorClockMs': 0,
          'speed': 1,
        }),
        throwsFormatException,
      );
    });

    test('15 音布局可以解析并完整序列化', () {
      final pads = List.generate(
        15,
        (index) => {
          'noteKey': index == 0 ? 'low_3_center' : 'mid_${index % 7 + 1}',
          'x': .5,
          'y': .5,
          'radius': .06,
          'color': index == 0 ? '#45A3FF80' : '#63D785',
          'label': '${index + 1}',
          'octaveLabel': 'M',
          'audioAsset': 'mid_1.wav',
        },
      );
      final dto = LayoutDto.fromJson({
        'schemaVersion': 1,
        'revision': 16,
        'pads': pads,
      });

      expect(dto.pads, hasLength(15));
      expect(dto.toDomain().revision, 16);
      expect(dto.toDomain().pads.first.colorValue, 0x8045A3FF);
      expect(dto.toJson()['pads'], hasLength(15));
      expect(
        (dto.toJson()['pads'] as List).first,
        containsPair('audioAsset', 'mid_1.wav'),
      );
    });

    test('投影视觉 PUT 会保留全部字段', () {
      final dto = ProjectionVisualSettingsDto.fromJson(const {
        'showPerformanceInfo': true,
        'approachRingWidth': 5.0,
        'approachRingOpacity': 1.0,
        'lowPadScale': 1.0,
        'midPadScale': 1.0,
        'highPadScale': 1.0,
        'centerPadScale': 1.0,
      });

      expect(dto.toJson(), hasLength(7));
      expect(dto.toJson(), containsPair('centerPadScale', 1.0));
    });
  });
}
