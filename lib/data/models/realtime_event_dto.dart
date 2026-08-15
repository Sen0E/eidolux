import 'dart:convert';

import '../../domain/models/realtime_event.dart';
import '../../domain/models/scheduled_notes.dart';
import 'api_dtos.dart';

class RealtimeEventDto {
  const RealtimeEventDto({
    required this.protocolVersion,
    required this.type,
    required this.sequence,
    required this.serverTimeMs,
    required this.payload,
  });

  factory RealtimeEventDto.fromMessage(String message) {
    final decoded = jsonDecode(message);
    if (decoded is! Map) throw const FormatException('实时事件必须为对象');
    final json = Map<String, dynamic>.from(decoded);
    final payload = json['payload'];
    if (payload is! Map) throw const FormatException('实时事件 payload 必须为对象');
    final protocolVersion = json['protocolVersion'];
    final sequence = json['sequence'];
    final serverTimeMs = json['serverTimeMs'];
    final type = json['type'];
    if (protocolVersion is! int ||
        sequence is! int ||
        serverTimeMs is! num ||
        type is! String) {
      throw const FormatException('实时事件信封字段类型错误');
    }
    if (protocolVersion != 1) {
      throw FormatException('不支持的实时协议版本: $protocolVersion');
    }
    return RealtimeEventDto(
      protocolVersion: protocolVersion,
      type: type,
      sequence: sequence,
      serverTimeMs: serverTimeMs.toDouble(),
      payload: Map<String, dynamic>.from(payload),
    );
  }

  final int protocolVersion;
  final String type;
  final int sequence;
  final double serverTimeMs;
  final Map<String, dynamic> payload;

  RealtimeEvent? toDomain() {
    if (type == 'playback.snapshot' ||
        type.startsWith('playback.') ||
        type == 'score.changed') {
      return RealtimePlaybackEvent(
        sequence: sequence,
        serverTimeMs: serverTimeMs,
        playback: PlaybackSnapshotDto.fromJson(payload).toDomain(),
      );
    }
    return switch (type) {
      'layout.changed' => RealtimeLayoutEvent(
        sequence: sequence,
        serverTimeMs: serverTimeMs,
        layout: LayoutDto.fromJson(payload).toDomain(),
      ),
      'ending_animation.changed' => RealtimeEndingAnimationEvent(
        sequence: sequence,
        serverTimeMs: serverTimeMs,
        settings: EndingAnimationDto.fromJson(payload).toDomain(),
      ),
      'projection_visuals.changed' => RealtimeProjectionVisualsEvent(
        sequence: sequence,
        serverTimeMs: serverTimeMs,
        settings: ProjectionVisualSettingsDto.fromJson(payload).toDomain(),
      ),
      'clock.pong' => RealtimeClockPongEvent(
        sequence: sequence,
        serverTimeMs: serverTimeMs,
        clientTimeMs: (payload['clientTimeMs'] as num).toDouble(),
      ),
      'notes.scheduled' => RealtimeNotesScheduledEvent(
        sequence: sequence,
        serverTimeMs: serverTimeMs,
        window: _scheduledNotes(payload),
      ),
      _ => null,
    };
  }

  ScheduledNotesWindow _scheduledNotes(Map<String, dynamic> json) {
    final rawNotes = json['notes'];
    if (rawNotes is! List) {
      throw const FormatException('notes.scheduled 的 notes 必须为数组');
    }
    return ScheduledNotesWindow(
      scoreId: json['scoreId'] as String,
      windowStartMs: (json['windowStartMs'] as num).toDouble(),
      windowEndMs: (json['windowEndMs'] as num).toDouble(),
      notes: List.unmodifiable(
        rawNotes.map((raw) {
          final note = Map<String, dynamic>.from(raw as Map);
          return ScheduledNote(
            id: note['id'] as String,
            timeMs: (note['timeMs'] as num).toDouble(),
            noteKey: note['noteKey'] as String,
            velocity: (note['velocity'] as num).toDouble(),
          );
        }),
      ),
    );
  }
}
