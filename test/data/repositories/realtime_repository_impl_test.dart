import 'dart:async';
import 'dart:convert';

import 'package:eidolux/data/repositories/realtime_repository_impl.dart';
import 'package:eidolux/data/services/projection_socket_service.dart';
import 'package:eidolux/domain/models/realtime_event.dart';
import 'package:eidolux/domain/services/playback_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('同一连接丢弃旧 sequence，重连后重新接受 sequence 1', () async {
    final socket = _FakeSocketClient();
    final repository = RealtimeRepositoryImpl(socket);
    addTearDown(repository.dispose);
    final events = <RealtimeEvent>[];
    repository.events.listen(events.add);

    socket.statusesController.add(RealtimeConnectionStatus.connected);
    socket.messagesController.add(_clockPong(sequence: 2));
    socket.messagesController.add(_clockPong(sequence: 1));
    await pumpEventQueue();
    expect(events.map((event) => event.sequence), [2]);

    socket.statusesController.add(RealtimeConnectionStatus.connected);
    socket.messagesController.add(_clockPong(sequence: 1));
    await pumpEventQueue();
    expect(events.map((event) => event.sequence), [2, 1]);
  });
}

String _clockPong({required int sequence}) {
  return jsonEncode({
    'protocolVersion': 1,
    'type': 'clock.pong',
    'sequence': sequence,
    'serverTimeMs': 1000,
    'payload': {'clientTimeMs': 900},
  });
}

class _FakeSocketClient implements ProjectionSocketClient {
  final messagesController = StreamController<String>.broadcast();
  final statusesController =
      StreamController<RealtimeConnectionStatus>.broadcast();

  @override
  final PlaybackClock playbackClock = PlaybackClock();

  @override
  Stream<String> get messages => messagesController.stream;

  @override
  Stream<RealtimeConnectionStatus> get statuses => statusesController.stream;

  @override
  Future<void> connect(String endpoint) async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> dispose() async {
    await messagesController.close();
    await statusesController.close();
  }
}
