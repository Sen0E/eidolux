import '../../domain/models/device_health.dart';
import '../../domain/models/drum_layout.dart';
import '../../domain/models/playback.dart';
import '../../domain/models/projection_settings.dart';
import '../../domain/models/score_summary.dart';

double _number(Object? value, String field) {
  if (value case num number) return number.toDouble();
  throw FormatException('字段 $field 必须为数字');
}

int _integer(Object? value, String field) {
  if (value case int number) return number;
  throw FormatException('字段 $field 必须为整数');
}

String _string(Object? value, String field) {
  if (value case String text) return text;
  throw FormatException('字段 $field 必须为字符串');
}

bool _boolean(Object? value, String field) {
  if (value case bool flag) return flag;
  throw FormatException('字段 $field 必须为布尔值');
}

class HealthDto {
  const HealthDto({required this.status, required this.version});

  factory HealthDto.fromJson(Map<String, dynamic> json) {
    return HealthDto(
      status: _string(json['status'], 'status'),
      version: _string(json['version'], 'version'),
    );
  }

  final String status;
  final String version;

  DeviceHealth toDomain() => DeviceHealth(status: status, version: version);
}

class PlaybackSnapshotDto {
  const PlaybackSnapshotDto({
    required this.status,
    required this.scoreId,
    required this.durationMs,
    required this.positionMs,
    required this.anchorPositionMs,
    required this.anchorClockMs,
    required this.speed,
  });

  factory PlaybackSnapshotDto.fromJson(Map<String, dynamic> json) {
    final status = _string(json['status'], 'status');
    if (!const {'stopped', 'playing', 'paused'}.contains(status)) {
      throw FormatException('未知播放状态: $status');
    }
    return PlaybackSnapshotDto(
      status: status,
      scoreId: _string(json['scoreId'], 'scoreId'),
      durationMs: _integer(json['durationMs'], 'durationMs'),
      positionMs: _number(json['positionMs'], 'positionMs'),
      anchorPositionMs: _number(json['anchorPositionMs'], 'anchorPositionMs'),
      anchorClockMs: _number(json['anchorClockMs'], 'anchorClockMs'),
      speed: _number(json['speed'], 'speed'),
    );
  }

  final String status;
  final String scoreId;
  final int durationMs;
  final double positionMs;
  final double anchorPositionMs;
  final double anchorClockMs;
  final double speed;

  PlaybackSnapshot toDomain() {
    return PlaybackSnapshot(
      status: PlaybackStatus.values.byName(status),
      scoreId: scoreId,
      durationMs: durationMs,
      positionMs: positionMs,
      anchorPositionMs: anchorPositionMs,
      anchorClockMs: anchorClockMs,
      speed: speed,
    );
  }
}

class ScoreSummaryDto {
  const ScoreSummaryDto({
    required this.id,
    required this.title,
    required this.durationMs,
    required this.noteCount,
  });

  factory ScoreSummaryDto.fromJson(Map<String, dynamic> json) {
    return ScoreSummaryDto(
      id: _string(json['id'], 'id'),
      title: _string(json['title'], 'title'),
      durationMs: _integer(json['durationMs'], 'durationMs'),
      noteCount: _integer(json['noteCount'], 'noteCount'),
    );
  }

  final String id;
  final String title;
  final int durationMs;
  final int noteCount;

  ScoreSummary toDomain() {
    return ScoreSummary(
      id: id,
      title: title,
      durationMs: durationMs,
      noteCount: noteCount,
    );
  }
}

class LayoutPadDto {
  const LayoutPadDto({
    required this.noteKey,
    required this.x,
    required this.y,
    required this.radius,
    required this.color,
    required this.label,
    required this.octaveLabel,
    required this.audioAsset,
  });

  factory LayoutPadDto.fromJson(Map<String, dynamic> json) {
    return LayoutPadDto(
      noteKey: _string(json['noteKey'], 'noteKey'),
      x: _number(json['x'], 'x'),
      y: _number(json['y'], 'y'),
      radius: _number(json['radius'], 'radius'),
      color: _string(json['color'], 'color'),
      label: _string(json['label'], 'label'),
      octaveLabel: _string(json['octaveLabel'], 'octaveLabel'),
      audioAsset: _string(json['audioAsset'], 'audioAsset'),
    );
  }

  factory LayoutPadDto.fromDomain(LayoutPad pad) {
    return LayoutPadDto(
      noteKey: pad.noteKey,
      x: pad.x,
      y: pad.y,
      radius: pad.radius,
      color: pad.colorHex,
      label: pad.label,
      octaveLabel: pad.octaveLabel,
      audioAsset: pad.audioAsset,
    );
  }

  final String noteKey;
  final double x;
  final double y;
  final double radius;
  final String color;
  final String label;
  final String octaveLabel;
  final String audioAsset;

  Map<String, dynamic> toJson() => {
    'noteKey': noteKey,
    'x': x,
    'y': y,
    'radius': radius,
    'color': color,
    'label': label,
    'octaveLabel': octaveLabel,
    'audioAsset': audioAsset,
  };

  LayoutPad toDomain() {
    return LayoutPad(
      noteKey: noteKey,
      x: x,
      y: y,
      radius: radius,
      colorHex: color,
      label: label,
      octaveLabel: octaveLabel,
      audioAsset: audioAsset,
    );
  }
}

class LayoutDto {
  const LayoutDto({
    required this.schemaVersion,
    required this.revision,
    required this.pads,
  });

  factory LayoutDto.fromJson(Map<String, dynamic> json) {
    final rawPads = json['pads'];
    if (rawPads is! List) throw const FormatException('字段 pads 必须为数组');
    return LayoutDto(
      schemaVersion: _integer(json['schemaVersion'], 'schemaVersion'),
      revision: _integer(json['revision'], 'revision'),
      pads: rawPads
          .map(
            (item) =>
                LayoutPadDto.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
    );
  }

  factory LayoutDto.fromDomain(DrumLayout layout) {
    return LayoutDto(
      schemaVersion: layout.schemaVersion,
      revision: layout.revision,
      pads: layout.pads.map(LayoutPadDto.fromDomain).toList(growable: false),
    );
  }

  final int schemaVersion;
  final int revision;
  final List<LayoutPadDto> pads;

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'revision': revision,
    'pads': pads.map((pad) => pad.toJson()).toList(growable: false),
  };

  DrumLayout toDomain() {
    return DrumLayout(
      schemaVersion: schemaVersion,
      revision: revision,
      pads: List.unmodifiable(pads.map((pad) => pad.toDomain())),
    );
  }
}

class EndingAnimationDto {
  const EndingAnimationDto({required this.style});

  factory EndingAnimationDto.fromJson(Map<String, dynamic> json) {
    final style = _string(json['style'], 'style');
    if (!const {'calm', 'spectacular'}.contains(style)) {
      throw FormatException('未知结束动画: $style');
    }
    return EndingAnimationDto(style: style);
  }

  final String style;

  Map<String, dynamic> toJson() => {'style': style};

  EndingAnimationSettings toDomain() => EndingAnimationSettings(style: style);
}

class ProjectionVisualSettingsDto {
  const ProjectionVisualSettingsDto({
    required this.showPerformanceInfo,
    required this.approachRingWidth,
    required this.approachRingOpacity,
    required this.lowPadScale,
    required this.midPadScale,
    required this.highPadScale,
    required this.centerPadScale,
  });

  factory ProjectionVisualSettingsDto.fromJson(Map<String, dynamic> json) {
    return ProjectionVisualSettingsDto(
      showPerformanceInfo: _boolean(
        json['showPerformanceInfo'],
        'showPerformanceInfo',
      ),
      approachRingWidth: _number(
        json['approachRingWidth'],
        'approachRingWidth',
      ),
      approachRingOpacity: _number(
        json['approachRingOpacity'],
        'approachRingOpacity',
      ),
      lowPadScale: _number(json['lowPadScale'], 'lowPadScale'),
      midPadScale: _number(json['midPadScale'], 'midPadScale'),
      highPadScale: _number(json['highPadScale'], 'highPadScale'),
      centerPadScale: _number(json['centerPadScale'], 'centerPadScale'),
    );
  }

  factory ProjectionVisualSettingsDto.fromDomain(
    ProjectionVisualSettings settings,
  ) {
    return ProjectionVisualSettingsDto(
      showPerformanceInfo: settings.showPerformanceInfo,
      approachRingWidth: settings.approachRingWidth,
      approachRingOpacity: settings.approachRingOpacity,
      lowPadScale: settings.lowPadScale,
      midPadScale: settings.midPadScale,
      highPadScale: settings.highPadScale,
      centerPadScale: settings.centerPadScale,
    );
  }

  final bool showPerformanceInfo;
  final double approachRingWidth;
  final double approachRingOpacity;
  final double lowPadScale;
  final double midPadScale;
  final double highPadScale;
  final double centerPadScale;

  Map<String, dynamic> toJson() => {
    'showPerformanceInfo': showPerformanceInfo,
    'approachRingWidth': approachRingWidth,
    'approachRingOpacity': approachRingOpacity,
    'lowPadScale': lowPadScale,
    'midPadScale': midPadScale,
    'highPadScale': highPadScale,
    'centerPadScale': centerPadScale,
  };

  ProjectionVisualSettings toDomain() {
    return ProjectionVisualSettings(
      showPerformanceInfo: showPerformanceInfo,
      approachRingWidth: approachRingWidth,
      approachRingOpacity: approachRingOpacity,
      lowPadScale: lowPadScale,
      midPadScale: midPadScale,
      highPadScale: highPadScale,
      centerPadScale: centerPadScale,
    );
  }
}
