import '../../domain/models/app_snapshot.dart';
import '../../domain/models/drum_layout.dart';
import '../../domain/models/playback.dart';
import '../../domain/models/projection_settings.dart';
import '../../domain/repositories/drum_next_repository.dart';
import '../models/api_dtos.dart';
import '../services/drum_next_api_service.dart';

class DrumNextRepositoryImpl implements DrumNextRepository {
  DrumNextRepositoryImpl({required this.apiService});

  final DrumNextApiService apiService;
  AppSnapshot? _snapshot;

  @override
  Future<AppSnapshot> initialize(String endpoint) async {
    apiService.setEndpoint(endpoint);
    return refresh();
  }

  @override
  Future<AppSnapshot> refresh() async {
    final health = await apiService.getHealth();
    final values = await Future.wait<Object>([
      apiService.getPlayback(),
      apiService.getScores(),
      apiService.getLayout(),
      apiService.getEndingAnimation(),
      apiService.getProjectionVisuals(),
    ]);
    final playback = values[0] as PlaybackSnapshotDto;
    final scores = values[1] as List<ScoreSummaryDto>;
    final layout = values[2] as LayoutDto;
    final ending = values[3] as EndingAnimationDto;
    final visuals = values[4] as ProjectionVisualSettingsDto;
    final snapshot = AppSnapshot(
      health: health.toDomain(),
      playback: playback.toDomain(),
      scores: List.unmodifiable(scores.map((score) => score.toDomain())),
      layout: layout.toDomain(),
      endingAnimation: ending.toDomain(),
      projectionVisuals: visuals.toDomain(),
    );
    _snapshot = snapshot;
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> play() => _updatePlayback(apiService.play());

  @override
  Future<PlaybackSnapshot> pause() => _updatePlayback(apiService.pause());

  @override
  Future<PlaybackSnapshot> resume() => _updatePlayback(apiService.resume());

  @override
  Future<PlaybackSnapshot> stop() => _updatePlayback(apiService.stop());

  @override
  Future<PlaybackSnapshot> seek(double positionMs) {
    return _updatePlayback(apiService.seek(positionMs));
  }

  @override
  Future<PlaybackSnapshot> setSpeed(double speed) {
    return _updatePlayback(apiService.setSpeed(speed));
  }

  @override
  Future<PlaybackSnapshot> selectScore(String scoreId) {
    return _updatePlayback(apiService.selectScore(scoreId));
  }

  @override
  Future<DrumLayout> saveLayout(DrumLayout layout) async {
    final result = (await apiService.saveLayout(
      LayoutDto.fromDomain(layout),
    )).toDomain();
    _replaceSnapshot(layout: result);
    return result;
  }

  @override
  Future<DrumLayout> resetLayout() async {
    final result = (await apiService.resetLayout()).toDomain();
    _replaceSnapshot(layout: result);
    return result;
  }

  @override
  Future<EndingAnimationSettings> saveEndingAnimation(String style) async {
    final result = (await apiService.saveEndingAnimation(style)).toDomain();
    _replaceSnapshot(endingAnimation: result);
    return result;
  }

  @override
  Future<ProjectionVisualSettings> saveProjectionVisuals(
    ProjectionVisualSettings settings,
  ) async {
    final result = (await apiService.saveProjectionVisuals(
      ProjectionVisualSettingsDto.fromDomain(settings),
    )).toDomain();
    _replaceSnapshot(projectionVisuals: result);
    return result;
  }

  Future<PlaybackSnapshot> _updatePlayback(
    Future<PlaybackSnapshotDto> request,
  ) async {
    final result = (await request).toDomain();
    _replaceSnapshot(playback: result);
    return result;
  }

  void _replaceSnapshot({
    PlaybackSnapshot? playback,
    DrumLayout? layout,
    EndingAnimationSettings? endingAnimation,
    ProjectionVisualSettings? projectionVisuals,
  }) {
    final current = _snapshot;
    if (current == null) return;
    _snapshot = AppSnapshot(
      health: current.health,
      playback: playback ?? current.playback,
      scores: current.scores,
      layout: layout ?? current.layout,
      endingAnimation: endingAnimation ?? current.endingAnimation,
      projectionVisuals: projectionVisuals ?? current.projectionVisuals,
    );
  }
}
