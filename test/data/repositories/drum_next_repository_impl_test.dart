import 'dart:convert';

import 'package:eidolux/data/models/api_dtos.dart';
import 'package:eidolux/data/repositories/drum_next_repository_impl.dart';
import 'package:eidolux/data/services/drum_next_api_service.dart';
import 'package:eidolux/domain/models/drum_layout.dart';
import 'package:eidolux/domain/models/projection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('DrumNextRepository', () {
    test('规范化用户输入的 endpoint', () {
      expect(
        normalizeEndpoint('192.168.1.129').toString(),
        'http://192.168.1.129:8000',
      );
      expect(
        normalizeEndpoint('https://drum.local:9443/').toString(),
        'https://drum.local:9443',
      );
      expect(() => normalizeEndpoint('ftp://device'), throwsFormatException);
    });

    test('初始化并聚合服务端权威状态', () async {
      final requestedPaths = <String>[];
      final client = MockClient((request) async {
        requestedPaths.add(request.url.path);
        final body = switch (request.url.path) {
          '/api/v1/health' => {'status': 'ok', 'version': '0.1.0'},
          '/api/v1/playback' => {
            'status': 'stopped',
            'scoreId': '大鱼',
            'durationMs': 168154,
            'positionMs': 0.0,
            'anchorPositionMs': 0.0,
            'anchorClockMs': 53080.0,
            'speed': 1.0,
          },
          '/api/v1/scores' => [
            {'id': '大鱼', 'title': '大鱼', 'durationMs': 168154, 'noteCount': 365},
          ],
          '/api/v1/layout' => {
            'schemaVersion': 1,
            'revision': 16,
            'pads': List.generate(
              15,
              (index) => {
                'noteKey': index == 0
                    ? 'low_3_center'
                    : 'mid_${index % 7 + 1}_${index + 1}',
                'x': .5,
                'y': .5,
                'radius': .06,
                'color': '#45A3FF',
                'label': '${index + 1}',
                'octaveLabel': 'M',
                'audioAsset': 'mid_1.wav',
              },
            ),
          },
          '/api/v1/settings/ending-animation' => {'style': 'spectacular'},
          '/api/v1/settings/projection-visuals' => {
            'showPerformanceInfo': true,
            'approachRingWidth': 5.0,
            'approachRingOpacity': 1.0,
            'lowPadScale': 1.0,
            'midPadScale': 1.0,
            'highPadScale': 1.0,
            'centerPadScale': 1.0,
          },
          _ => throw StateError('Unexpected request: ${request.url}'),
        };
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final repository = DrumNextRepositoryImpl(
        apiService: DrumNextApiService(client: client),
      );

      final snapshot = await repository.initialize('192.168.1.129');

      expect(snapshot.health.version, '0.1.0');
      expect(snapshot.playback.scoreId, '大鱼');
      expect(snapshot.scores.single.noteCount, 365);
      expect(snapshot.layout.pads, hasLength(15));
      expect(snapshot.layout.revision, 16);
      expect(snapshot.endingAnimation.style, 'spectacular');
      expect(requestedPaths, hasLength(6));
    });

    test('播放命令通过 POST 发送且使用响应状态', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'status': 'playing',
            'scoreId': '大鱼',
            'durationMs': 168154,
            'positionMs': 0.0,
            'anchorPositionMs': 0.0,
            'anchorClockMs': 60000.0,
            'speed': 1.0,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final service = DrumNextApiService(client: client)
        ..setEndpoint('192.168.1.129');

      final playback = (await service.play()).toDomain();

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/v1/playback/play');
      expect(playback.status.name, 'playing');
    });

    test('布局 PUT 与 reset 使用完整响应替换状态', () async {
      final requests = <http.Request>[];
      final layoutBody = {
        'schemaVersion': 1,
        'revision': 18,
        'pads': [
          {
            'noteKey': 'mid_1',
            'x': .5,
            'y': .5,
            'radius': .08,
            'color': '#45A3FF',
            'label': '1',
            'octaveLabel': 'M',
            'audioAsset': 'mid_1.wav',
          },
        ],
      };
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(layoutBody), 200);
      });
      addTearDown(client.close);
      final service = DrumNextApiService(client: client)
        ..setEndpoint('192.168.1.129');
      const pad = LayoutPad(
        noteKey: 'mid_1',
        x: .5,
        y: .5,
        radius: .08,
        colorHex: '#45A3FF',
        label: '1',
        octaveLabel: 'M',
        audioAsset: 'mid_1.wav',
      );

      final saved = await service.saveLayout(
        LayoutDto.fromDomain(
          const DrumLayout(schemaVersion: 1, revision: 17, pads: [pad]),
        ),
      );
      final reset = await service.resetLayout();

      expect(requests.first.method, 'PUT');
      expect(requests.first.url.path, '/api/v1/layout');
      expect(jsonDecode(requests.first.body), containsPair('pads', isList));
      expect(requests.last.method, 'POST');
      expect(requests.last.url.path, '/api/v1/layout/reset');
      expect(saved.revision, 18);
      expect(reset.revision, 18);
    });

    test('投影视觉 PUT 始终提交全部七个字段', () async {
      late http.Request request;
      final responseBody = {
        'showPerformanceInfo': true,
        'approachRingWidth': 18.0,
        'approachRingOpacity': .65,
        'lowPadScale': 1.1,
        'midPadScale': .95,
        'highPadScale': 1.2,
        'centerPadScale': 1.3,
      };
      final client = MockClient((value) async {
        request = value;
        return http.Response(jsonEncode(responseBody), 200);
      });
      addTearDown(client.close);
      final service = DrumNextApiService(client: client)
        ..setEndpoint('192.168.1.129');
      const visuals = ProjectionVisualSettings(
        showPerformanceInfo: true,
        approachRingWidth: 18,
        approachRingOpacity: .65,
        lowPadScale: 1.1,
        midPadScale: .95,
        highPadScale: 1.2,
        centerPadScale: 1.3,
      );

      await service.saveProjectionVisuals(
        ProjectionVisualSettingsDto.fromDomain(visuals),
      );

      expect(request.method, 'PUT');
      expect(request.url.path, '/api/v1/settings/projection-visuals');
      expect(jsonDecode(request.body), hasLength(7));
      expect(jsonDecode(request.body), containsPair('centerPadScale', 1.3));
    });

    test('结束动画通过完整 PUT 保存', () async {
      late http.Request request;
      final client = MockClient((value) async {
        request = value;
        return http.Response(jsonEncode({'style': 'spectacular'}), 200);
      });
      addTearDown(client.close);
      final service = DrumNextApiService(client: client)
        ..setEndpoint('192.168.1.129');

      final result = await service.saveEndingAnimation('spectacular');

      expect(request.method, 'PUT');
      expect(request.url.path, '/api/v1/settings/ending-animation');
      expect(jsonDecode(request.body), {'style': 'spectacular'});
      expect(result.style, 'spectacular');
    });
  });
}
