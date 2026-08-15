import 'package:eidolux/data/repositories/drum_next_repository_impl.dart';
import 'package:eidolux/data/repositories/realtime_repository_impl.dart';
import 'package:eidolux/data/services/drum_next_api_service.dart';
import 'package:eidolux/data/services/projection_socket_service.dart';
import 'package:eidolux/domain/models/realtime_event.dart';
import 'package:eidolux/domain/use_cases/validate_drum_layout.dart';
import 'package:eidolux/domain/use_cases/validate_projection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  const endpoint = String.fromEnvironment('DRUMNEXT_LIVE_TEST_ENDPOINT');

  test(
    '真实设备初始化 smoke test',
    () async {
      final client = http.Client();
      addTearDown(client.close);
      final repository = DrumNextRepositoryImpl(
        apiService: DrumNextApiService(client: client),
      );

      final snapshot = await repository.initialize(endpoint);

      expect(snapshot.health.status, 'ok');
      expect(snapshot.scores, isNotEmpty);
      expect(snapshot.layout.pads, hasLength(15));
      expect(snapshot.layout.revision, greaterThanOrEqualTo(1));
      expect(DrumLayoutValidator.validate(snapshot.layout), isEmpty);
      expect(
        ProjectionSettingsValidator.validate(
          endingAnimation: snapshot.endingAnimation.style,
          visuals: snapshot.projectionVisuals,
        ),
        isNull,
      );
    },
    skip: endpoint.isEmpty ? '未提供 DRUMNEXT_LIVE_TEST_ENDPOINT' : false,
  );

  test(
    '真实设备 WebSocket 初始快照 smoke test',
    () async {
      final repository = RealtimeRepositoryImpl(ProjectionSocketService());
      addTearDown(repository.dispose);
      final firstPlayback = repository.events
          .where((event) => event is RealtimePlaybackEvent)
          .cast<RealtimePlaybackEvent>()
          .first
          .timeout(const Duration(seconds: 10));
      final firstNotes = repository.events
          .where((event) => event is RealtimeNotesScheduledEvent)
          .cast<RealtimeNotesScheduledEvent>()
          .first
          .timeout(const Duration(seconds: 10));
      final firstPong = repository.events
          .where((event) => event is RealtimeClockPongEvent)
          .cast<RealtimeClockPongEvent>()
          .first
          .timeout(const Duration(seconds: 10));

      await repository.connect(endpoint);
      final event = await firstPlayback;
      final notes = await firstNotes;
      await firstPong;

      expect(event.sequence, greaterThan(0));
      expect(event.playback.durationMs, greaterThanOrEqualTo(0));
      expect(notes.window.scoreId, event.playback.scoreId);
      expect(repository.playbackClock.offsetMs, isNotNull);
    },
    skip: endpoint.isEmpty ? '未提供 DRUMNEXT_LIVE_TEST_ENDPOINT' : false,
  );
}
