import '../models/app_snapshot.dart';
import '../models/drum_layout.dart';
import '../models/playback.dart';
import '../models/projection_settings.dart';

abstract interface class DrumNextRepository {
  Future<AppSnapshot> initialize(String endpoint);

  Future<AppSnapshot> refresh();

  Future<PlaybackSnapshot> play();

  Future<PlaybackSnapshot> pause();

  Future<PlaybackSnapshot> resume();

  Future<PlaybackSnapshot> stop();

  Future<PlaybackSnapshot> seek(double positionMs);

  Future<PlaybackSnapshot> setSpeed(double speed);

  Future<PlaybackSnapshot> selectScore(String scoreId);

  Future<DrumLayout> saveLayout(DrumLayout layout);

  Future<DrumLayout> resetLayout();

  Future<EndingAnimationSettings> saveEndingAnimation(String style);

  Future<ProjectionVisualSettings> saveProjectionVisuals(
    ProjectionVisualSettings settings,
  );
}
