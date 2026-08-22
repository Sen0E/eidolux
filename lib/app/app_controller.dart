import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/models/app_snapshot.dart';
import '../domain/models/drum_layout.dart';
import '../domain/models/playback.dart';
import '../domain/models/projection_settings.dart';
import '../domain/models/realtime_event.dart';
import '../domain/models/scheduled_notes.dart';
import '../domain/models/score_summary.dart';
import '../domain/repositories/drum_next_repository.dart';
import '../domain/repositories/endpoint_preferences_repository.dart';
import '../domain/repositories/realtime_repository.dart';
import '../domain/services/local_network_availability.dart';
import '../domain/services/playback_clock.dart';
import '../domain/use_cases/validate_drum_layout.dart';
import '../domain/use_cases/validate_projection_settings.dart';

export '../domain/models/drum_layout.dart' show LayoutPad;
export '../domain/models/playback.dart' show PlaybackStatus;
export '../domain/models/realtime_event.dart' show RealtimeConnectionStatus;
export '../domain/models/score_summary.dart' show ScoreSummary;

class AppController extends ChangeNotifier {
  AppController([
    this._repository,
    this._realtimeRepository,
    this._endpointPreferences,
    this._localNetworkAvailability,
  ]) : _scores = List.of(_demoScores),
       _selectedScore = _demoScores.first,
       _pads = _previewPads.map((pad) => pad.copyWith()).toList() {
    _realtimeEventSubscription = _realtimeRepository?.events.listen(
      _onRealtimeEvent,
    );
    _realtimeStatusSubscription = _realtimeRepository?.connectionStates.listen(
      _onRealtimeStatus,
    );
    _committedLayout = _currentLayout();
    _capturePreviewPlayback();
  }

  static const _demoScores = <ScoreSummary>[
    ScoreSummary(
      id: 'demo-01',
      title: '青花瓷',
      durationMs: 135000,
      noteCount: 86,
    ),
    ScoreSummary(
      id: 'demo-02',
      title: '烟雨行舟',
      durationMs: 188000,
      noteCount: 112,
    ),
    ScoreSummary(
      id: 'demo-03',
      title: '茉莉花',
      durationMs: 108000,
      noteCount: 64,
    ),
    ScoreSummary(
      id: 'demo-04',
      title: '大鱼',
      durationMs: 222000,
      noteCount: 128,
    ),
  ];

  static const _previewPads = <LayoutPad>[
    LayoutPad(
      noteKey: 'mid_1_center',
      x: .500,
      y: .500,
      radius: .095,
      colorHex: '#C0A260',
      label: '1',
      octaveLabel: 'M',
      audioAsset: 'mid_1.wav',
    ),
    LayoutPad(
      noteKey: 'mid_2',
      x: .500,
      y: .255,
      radius: .078,
      colorHex: '#517B68',
      label: '2',
      octaveLabel: 'M',
      audioAsset: 'mid_2.wav',
    ),
    LayoutPad(
      noteKey: 'mid_3',
      x: .608,
      y: .347,
      radius: .078,
      colorHex: '#759B82',
      label: '3',
      octaveLabel: 'M',
      audioAsset: 'mid_3.wav',
    ),
    LayoutPad(
      noteKey: 'mid_4',
      x: .634,
      y: .555,
      radius: .078,
      colorHex: '#557F73',
      label: '4',
      octaveLabel: 'M',
      audioAsset: 'mid_4.wav',
    ),
    LayoutPad(
      noteKey: 'mid_5',
      x: .560,
      y: .721,
      radius: .078,
      colorHex: '#315E50',
      label: '5',
      octaveLabel: 'M',
      audioAsset: 'mid_5.wav',
    ),
    LayoutPad(
      noteKey: 'mid_6',
      x: .440,
      y: .721,
      radius: .078,
      colorHex: '#557F73',
      label: '6',
      octaveLabel: 'M',
      audioAsset: 'mid_6.wav',
    ),
    LayoutPad(
      noteKey: 'mid_7',
      x: .366,
      y: .555,
      radius: .078,
      colorHex: '#6F8F78',
      label: '7',
      octaveLabel: 'M',
      audioAsset: 'mid_7.wav',
    ),
    LayoutPad(
      noteKey: 'high_1',
      x: .393,
      y: .347,
      radius: .078,
      colorHex: '#789783',
      label: '8',
      octaveLabel: 'H',
      audioAsset: 'high_1.wav',
    ),
    LayoutPad(
      noteKey: 'low_1',
      x: .500,
      y: .110,
      radius: .062,
      colorHex: '#86A58E',
      label: '9',
      octaveLabel: 'L',
      audioAsset: 'low_1.wav',
    ),
    LayoutPad(
      noteKey: 'low_2',
      x: .672,
      y: .257,
      radius: .062,
      colorHex: '#6C927E',
      label: '10',
      octaveLabel: 'L',
      audioAsset: 'low_2.wav',
    ),
    LayoutPad(
      noteKey: 'low_3',
      x: .714,
      y: .587,
      radius: .062,
      colorHex: '#86A58E',
      label: '11',
      octaveLabel: 'L',
      audioAsset: 'low_3.wav',
    ),
    LayoutPad(
      noteKey: 'low_4',
      x: .595,
      y: .851,
      radius: .062,
      colorHex: '#6C927E',
      label: '12',
      octaveLabel: 'L',
      audioAsset: 'low_4.wav',
    ),
    LayoutPad(
      noteKey: 'low_5',
      x: .405,
      y: .851,
      radius: .062,
      colorHex: '#86A58E',
      label: '13',
      octaveLabel: 'L',
      audioAsset: 'low_5.wav',
    ),
    LayoutPad(
      noteKey: 'low_6',
      x: .286,
      y: .587,
      radius: .062,
      colorHex: '#6C927E',
      label: '14',
      octaveLabel: 'L',
      audioAsset: 'low_6.wav',
    ),
    LayoutPad(
      noteKey: 'low_7',
      x: .328,
      y: .257,
      radius: .062,
      colorHex: '#86A58E',
      label: '15',
      octaveLabel: 'L',
      audioAsset: 'low_7.wav',
    ),
  ];

  final DrumNextRepository? _repository;
  final RealtimeRepository? _realtimeRepository;
  final EndpointPreferencesRepository? _endpointPreferences;
  final LocalNetworkAvailability? _localNetworkAvailability;
  StreamSubscription<RealtimeEvent>? _realtimeEventSubscription;
  StreamSubscription<RealtimeConnectionStatus>? _realtimeStatusSubscription;
  Timer? _playbackTicker;
  final PlaybackClock _previewPlaybackClock = PlaybackClock();
  int _tabIndex = 0;
  bool _previewMode = false;
  bool _connected = false;
  bool _connecting = false;
  bool _refreshing = false;
  bool _commandRunning = false;
  bool _starting = false;
  bool _hasRealtimeConnected = false;
  RealtimeConnectionStatus _realtimeStatus =
      RealtimeConnectionStatus.disconnected;
  String _endpoint = '';
  String _serviceVersion = '--';
  String? _lastError;
  late List<ScoreSummary> _scores;
  late ScoreSummary _selectedScore;
  PlaybackStatus _playbackStatus = PlaybackStatus.stopped;
  double _positionMs = 24000;
  int _durationMs = 135000;
  double _speed = 1;
  ScheduledNotesWindow? _scheduledNotes;
  late List<LayoutPad> _pads;
  DrumLayout? _committedLayout;
  int _layoutSchemaVersion = 1;
  int _layoutRevision = 1;
  String _selectedPadId = 'mid_1_center';
  bool _layoutDirty = false;
  bool _layoutConflict = false;
  String _endingAnimation = 'calm';
  ProjectionVisualSettings _projectionVisuals = const ProjectionVisualSettings(
    showPerformanceInfo: false,
    approachRingWidth: 14,
    approachRingOpacity: .22,
    lowPadScale: 1,
    midPadScale: 1,
    highPadScale: 1,
    centerPadScale: 1,
  );
  String _committedEndingAnimation = 'calm';
  ProjectionVisualSettings _committedProjectionVisuals =
      const ProjectionVisualSettings(
        showPerformanceInfo: false,
        approachRingWidth: 14,
        approachRingOpacity: .22,
        lowPadScale: 1,
        midPadScale: 1,
        highPadScale: 1,
        centerPadScale: 1,
      );
  bool _settingsDirty = false;
  bool _settingsConflict = false;

  int get tabIndex => _tabIndex;
  bool get previewMode => _previewMode;
  bool get connected => _connected;
  bool get connecting => _connecting;
  bool get refreshing => _refreshing;
  bool get commandRunning => _commandRunning;
  bool get starting => _starting;
  RealtimeConnectionStatus get realtimeStatus => _realtimeStatus;
  bool get realtimeConnected =>
      _realtimeStatus == RealtimeConnectionStatus.connected;
  bool get realtimeReconnecting =>
      _realtimeStatus == RealtimeConnectionStatus.connecting ||
      _realtimeStatus == RealtimeConnectionStatus.reconnecting;
  String get endpoint => _endpoint;
  String get serviceVersion => _serviceVersion;
  String? get lastError => _lastError;
  List<ScoreSummary> get scores => List.unmodifiable(_scores);
  ScoreSummary get selectedScore => _selectedScore;
  PlaybackStatus get playbackStatus => _playbackStatus;
  PlaybackClock get _playbackClock =>
      _realtimeRepository?.playbackClock ?? _previewPlaybackClock;
  double get progress => _durationMs <= 0
      ? 0
      : (_playbackClock.estimatedPositionMs() / _durationMs).clamp(0, 1);

  double get speed => _speed;
  List<LayoutPad> get pads => List.unmodifiable(_pads);
  int get layoutRevision => _layoutRevision;
  String get selectedPadId => _selectedPadId;
  bool get layoutDirty => _layoutDirty;
  bool get layoutConflict => _layoutConflict;
  String? get layoutValidationMessage =>
      _layoutValidationMessage(_currentLayout());
  String get endingAnimation => _endingAnimation;
  bool get showPerformance => _projectionVisuals.showPerformanceInfo;
  double get ringOpacity => _projectionVisuals.approachRingOpacity;
  double get ringWidth => _projectionVisuals.approachRingWidth;
  double get lowPadScale => _projectionVisuals.lowPadScale;
  double get midPadScale => _projectionVisuals.midPadScale;
  double get highPadScale => _projectionVisuals.highPadScale;
  double get centerPadScale => _projectionVisuals.centerPadScale;
  bool get settingsDirty => _settingsDirty;
  bool get settingsConflict => _settingsConflict;
  ScheduledNote? get nextScheduledNote {
    final window = _scheduledNotes;
    if (window == null || window.scoreId != _selectedScore.id) return null;
    final position = _playbackClock.estimatedPositionMs();
    for (final note in window.notes) {
      if (note.timeMs >= position - 80) return note;
    }
    return null;
  }

  String get practiceHighlightedPadId =>
      nextScheduledNote?.noteKey ?? _selectedPadId;

  void enterPreview() {
    _previewMode = true;
    _connected = false;
    _lastError = null;
    notifyListeners();
  }

  Future<bool> restoreSavedConnection() async {
    final preferences = _endpointPreferences;
    if (preferences == null) return false;
    _starting = true;
    notifyListeners();
    try {
      final endpoint = await preferences.readEndpoint();
      if (endpoint == null || endpoint.trim().isEmpty) return false;
      _endpoint = _displayEndpoint(endpoint);
      final networkAvailability = _localNetworkAvailability;
      if (networkAvailability != null &&
          !await networkAvailability.containsEndpointSegment(endpoint)) {
        return false;
      }
      return await connect(endpoint);
    } catch (error, stackTrace) {
      debugPrint('Restore endpoint failed: $error\n$stackTrace');
      _lastError = '读取上次连接信息失败，请重新输入设备地址。';
      return false;
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  Future<bool> connect(String input) async {
    final repository = _repository;
    if (input.trim().isEmpty || repository == null) return false;
    _connecting = true;
    _lastError = null;
    notifyListeners();
    try {
      await _realtimeRepository?.disconnect();
      final snapshot = await repository.initialize(input);
      _endpoint = _displayEndpoint(input);
      _applySnapshot(snapshot);
      _connected = true;
      _previewMode = false;
      try {
        await _endpointPreferences?.saveEndpoint(_endpoint);
      } catch (error) {
        debugPrint('Persist endpoint failed: $error');
      }
      final realtime = _realtimeRepository;
      if (realtime != null) {
        unawaited(
          realtime.connect(_endpoint).catchError((Object error) {
            debugPrint('Realtime connect failed: $error');
          }),
        );
      }
      return true;
    } catch (error, stackTrace) {
      debugPrint('DrumNext connect failed: $error\n$stackTrace');
      _lastError = '无法连接设备，请确认地址、端口与局域网状态。';
      _connected = false;
      return false;
    } finally {
      _connecting = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final repository = _repository;
    if (!_connected || repository == null || _refreshing) return;
    _refreshing = true;
    _lastError = null;
    notifyListeners();
    try {
      _applySnapshot(await repository.refresh(), preserveDrafts: true);
    } catch (error, stackTrace) {
      debugPrint('DrumNext refresh failed: $error\n$stackTrace');
      _lastError = '刷新失败，当前显示的设备数据可能已过期。';
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  void disconnect() {
    unawaited(_realtimeRepository?.disconnect() ?? Future<void>.value());
    _connected = false;
    _previewMode = true;
    _hasRealtimeConnected = false;
    _realtimeStatus = RealtimeConnectionStatus.disconnected;
    _lastError = null;
    _stopPlaybackTicker();
    notifyListeners();
  }

  Future<void> suspendRealtime() async {
    await _realtimeRepository?.disconnect();
  }

  Future<void> resumeRealtime() async {
    final realtime = _realtimeRepository;
    if (!_connected || realtime == null || _endpoint.isEmpty) return;
    await refresh();
    await realtime.connect(_endpoint);
  }

  void clearError() {
    _lastError = null;
    notifyListeners();
  }

  void selectTab(int value) {
    _tabIndex = value;
    notifyListeners();
  }

  Future<void> selectScore(ScoreSummary score, {bool play = false}) async {
    if (_commandRunning) return;
    if (!_connected || _repository == null) {
      _selectedScore = score;
      _positionMs = 0;
      if (play) {
        _playbackStatus = PlaybackStatus.playing;
        _tabIndex = 2;
      }
      _capturePreviewPlayback();
      _syncPlaybackTicker();
      notifyListeners();
      return;
    }
    _beginCommand();
    var scoreChanged = false;
    try {
      _applyPlayback(await _repository.selectScore(score.id));
      scoreChanged = true;
      if (play) {
        _applyPlayback(await _repository.play());
        _tabIndex = 2;
      }
    } catch (error, stackTrace) {
      debugPrint('Select score failed: $error\n$stackTrace');
      _lastError = scoreChanged ? '已切换乐谱，但设备未能开始播放，请重试。' : '切换乐谱失败，设备仍保留原乐谱。';
    } finally {
      _endCommand();
    }
  }

  Future<void> togglePlayback() async {
    if (_commandRunning) return;
    if (!_connected || _repository == null) {
      if (_playbackStatus == PlaybackStatus.playing) {
        _positionMs = progress * _durationMs;
      }
      _playbackStatus = _playbackStatus == PlaybackStatus.playing
          ? PlaybackStatus.paused
          : PlaybackStatus.playing;
      _capturePreviewPlayback();
      _syncPlaybackTicker();
      notifyListeners();
      return;
    }
    _beginCommand();
    try {
      final response = switch (_playbackStatus) {
        PlaybackStatus.playing => _repository.pause(),
        PlaybackStatus.paused => _repository.resume(),
        PlaybackStatus.stopped => _repository.play(),
      };
      _applyPlayback(await response);
    } catch (error, stackTrace) {
      debugPrint('Playback command failed: $error\n$stackTrace');
      _lastError = '播放控制失败，设备状态未更改。';
    } finally {
      _endCommand();
    }
  }

  Future<void> stopPlayback() async {
    if (_commandRunning) return;
    if (!_connected || _repository == null) {
      _playbackStatus = PlaybackStatus.stopped;
      _positionMs = 0;
      _capturePreviewPlayback();
      _syncPlaybackTicker();
      notifyListeners();
      return;
    }
    _beginCommand();
    try {
      _applyPlayback(await _repository.stop());
    } catch (error, stackTrace) {
      debugPrint('Stop playback failed: $error\n$stackTrace');
      _lastError = '停止失败，请稍后重试。';
    } finally {
      _endCommand();
    }
  }

  void setProgress(double value) {
    _positionMs = value.clamp(0.0, 1.0) * _durationMs;
    _capturePreviewPlayback();
    notifyListeners();
  }

  Future<void> seekTo(double value) async {
    setProgress(value);
    if (!_connected || _repository == null || _commandRunning) return;
    _beginCommand();
    try {
      _applyPlayback(await _repository.seek(_positionMs));
    } catch (error, stackTrace) {
      debugPrint('Seek failed: $error\n$stackTrace');
      _lastError = '跳转结果未确认，正在重新读取设备状态。';
      try {
        _applySnapshot(await _repository.refresh(), preserveDrafts: true);
      } catch (refreshError) {
        debugPrint('Seek confirmation failed: $refreshError');
      }
    } finally {
      _endCommand();
    }
  }

  Future<void> cycleSpeed() async {
    if (_commandRunning) return;
    const values = <double>[.75, 1, 1.25, 1.5];
    final next = values[(values.indexOf(_speed) + 1) % values.length];
    if (!_connected || _repository == null) {
      if (_playbackStatus == PlaybackStatus.playing) {
        _positionMs = progress * _durationMs;
        _capturePreviewPlayback();
      }
      _speed = next;
      _capturePreviewPlayback();
      notifyListeners();
      return;
    }
    _beginCommand();
    try {
      _applyPlayback(await _repository.setSpeed(next));
    } catch (error, stackTrace) {
      debugPrint('Set speed failed: $error\n$stackTrace');
      _lastError = '倍速设置失败，设备仍保持原速度。';
    } finally {
      _endCommand();
    }
  }

  void selectPad(String id) {
    _selectedPadId = id;
    notifyListeners();
  }

  void movePad(String id, double x, double y) {
    final index = _pads.indexWhere((pad) => pad.id == id);
    if (index < 0) return;
    final pad = _pads[index];
    _pads[index] = pad.copyWith(
      x: x.clamp(pad.radius, 1 - pad.radius),
      y: y.clamp(pad.radius, 1 - pad.radius),
    );
    _selectedPadId = id;
    _updateLayoutDirty();
    notifyListeners();
  }

  void nudgeSelectedPad(double deltaX, double deltaY) {
    final index = _pads.indexWhere((pad) => pad.id == _selectedPadId);
    if (index < 0) return;
    final pad = _pads[index];
    movePad(pad.id, pad.x + deltaX, pad.y + deltaY);
  }

  void setSelectedPadRadius(double value) {
    final index = _pads.indexWhere((pad) => pad.id == _selectedPadId);
    if (index < 0) return;
    final pad = _pads[index];
    final maximum = [
      .25,
      pad.x,
      1 - pad.x,
      pad.y,
      1 - pad.y,
    ].reduce((a, b) => a < b ? a : b);
    if (maximum <= 0) return;
    _pads[index] = pad.copyWith(radius: value.clamp(.001, maximum));
    _updateLayoutDirty();
    notifyListeners();
  }

  Future<bool> saveLayout() async {
    if (_commandRunning) return false;
    if (_layoutConflict) {
      _lastError = '设备布局已被其他客户端修改，请先选择重新加载或仍然覆盖。';
      notifyListeners();
      return false;
    }
    final draft = _currentLayout();
    final validationMessage = _layoutValidationMessage(draft);
    if (validationMessage != null) {
      _lastError = validationMessage;
      notifyListeners();
      return false;
    }
    if (!_connected || _repository == null) {
      _committedLayout = draft;
      _layoutDirty = false;
      notifyListeners();
      return true;
    }
    _beginCommand();
    try {
      final result = await _repository.saveLayout(draft);
      _applyLayout(result);
      _layoutDirty = false;
      return true;
    } catch (error, stackTrace) {
      debugPrint('Save layout failed: $error\n$stackTrace');
      _lastError = '布局保存失败，本地草稿已保留。';
      return false;
    } finally {
      _endCommand();
    }
  }

  void discardLayoutChanges() {
    final committed = _committedLayout;
    if (committed == null) return;
    _replaceLayoutDraft(committed);
    _layoutDirty = false;
    _layoutConflict = false;
    _lastError = null;
    notifyListeners();
  }

  void keepLayoutDraft() {
    _layoutConflict = false;
    _lastError = null;
    notifyListeners();
  }

  void reloadRemoteLayout() => discardLayoutChanges();

  Future<void> resetLayout() async {
    if (_commandRunning) return;
    if (!_connected || _repository == null) {
      _pads = _previewPads.map((pad) => pad.copyWith()).toList();
      _selectedPadId = _pads.first.id;
      _updateLayoutDirty();
      _layoutConflict = false;
      notifyListeners();
      return;
    }
    _beginCommand();
    try {
      _applyLayout(await _repository.resetLayout());
      _layoutDirty = false;
    } catch (error, stackTrace) {
      debugPrint('Reset layout failed: $error\n$stackTrace');
      _lastError = '恢复默认布局失败，当前草稿未改变。';
    } finally {
      _endCommand();
    }
  }

  void setEndingAnimation(String value) {
    _endingAnimation = value;
    _updateSettingsDirty();
    notifyListeners();
  }

  void setShowPerformance(bool value) {
    _projectionVisuals = _projectionVisuals.copyWith(
      showPerformanceInfo: value,
    );
    _updateSettingsDirty();
    notifyListeners();
  }

  void setRingOpacity(double value) {
    _projectionVisuals = _projectionVisuals.copyWith(
      approachRingOpacity: value.clamp(.05, 1),
    );
    _updateSettingsDirty();
    notifyListeners();
  }

  void setRingWidth(double value) {
    _projectionVisuals = _projectionVisuals.copyWith(
      approachRingWidth: value.clamp(2, 40),
    );
    _updateSettingsDirty();
    notifyListeners();
  }

  void setLowPadScale(double value) {
    _projectionVisuals = _projectionVisuals.copyWith(
      lowPadScale: value.clamp(.5, 2),
    );
    _updateSettingsDirty();
    notifyListeners();
  }

  void setMidPadScale(double value) {
    _projectionVisuals = _projectionVisuals.copyWith(
      midPadScale: value.clamp(.5, 2),
    );
    _updateSettingsDirty();
    notifyListeners();
  }

  void setHighPadScale(double value) {
    _projectionVisuals = _projectionVisuals.copyWith(
      highPadScale: value.clamp(.5, 2),
    );
    _updateSettingsDirty();
    notifyListeners();
  }

  void setCenterPadScale(double value) {
    _projectionVisuals = _projectionVisuals.copyWith(
      centerPadScale: value.clamp(.5, 2),
    );
    _updateSettingsDirty();
    notifyListeners();
  }

  Future<bool> saveSettings() async {
    if (_commandRunning) return false;
    if (_settingsConflict) {
      _lastError = '设备设置已被其他客户端修改，请先选择重新加载或仍然覆盖。';
      notifyListeners();
      return false;
    }
    final validationMessage = ProjectionSettingsValidator.validate(
      endingAnimation: _endingAnimation,
      visuals: _projectionVisuals,
    );
    if (validationMessage != null) {
      _lastError = validationMessage;
      notifyListeners();
      return false;
    }
    if (!_connected || _repository == null) {
      _committedEndingAnimation = _endingAnimation;
      _committedProjectionVisuals = _projectionVisuals;
      _settingsDirty = false;
      notifyListeners();
      return true;
    }
    _beginCommand();
    var endingSaved = false;
    try {
      final ending = await _repository.saveEndingAnimation(_endingAnimation);
      _endingAnimation = ending.style;
      _committedEndingAnimation = ending.style;
      endingSaved = true;
      _projectionVisuals = await _repository.saveProjectionVisuals(
        _projectionVisuals,
      );
      _committedProjectionVisuals = _projectionVisuals;
      _settingsDirty = false;
      return true;
    } catch (error, stackTrace) {
      debugPrint('Save settings failed: $error\n$stackTrace');
      _updateSettingsDirty();
      _lastError = endingSaved
          ? '结束动画已保存，但投影视觉保存失败；未完成的草稿仍保留。'
          : '设置保存失败，本地草稿已保留。';
      return false;
    } finally {
      _endCommand();
    }
  }

  void discardSettingsChanges() {
    _endingAnimation = _committedEndingAnimation;
    _projectionVisuals = _committedProjectionVisuals;
    _settingsDirty = false;
    _settingsConflict = false;
    _lastError = null;
    notifyListeners();
  }

  void keepSettingsDraft() {
    _settingsConflict = false;
    _lastError = null;
    notifyListeners();
  }

  void reloadRemoteSettings() => discardSettingsChanges();

  void _applySnapshot(AppSnapshot snapshot, {bool preserveDrafts = false}) {
    _serviceVersion = snapshot.health.version;
    _scores = List.of(snapshot.scores);
    _applyPlayback(snapshot.playback);
    if (_scores.isNotEmpty) {
      _selectedScore = _scores.firstWhere(
        (score) => score.id == snapshot.playback.scoreId,
        orElse: () => _scores.first,
      );
    }
    if (preserveDrafts && _layoutDirty) {
      if (_layoutsEquivalent(_currentLayout(), snapshot.layout)) {
        _committedLayout = snapshot.layout;
        _layoutRevision = snapshot.layout.revision;
        _layoutDirty = false;
        _layoutConflict = false;
      } else if (snapshot.layout.revision > _layoutRevision) {
        _committedLayout = snapshot.layout;
        _layoutConflict = true;
      }
    } else {
      _applyLayout(snapshot.layout);
      _layoutDirty = false;
    }
    if (preserveDrafts && _settingsDirty) {
      final remoteChanged =
          _committedEndingAnimation != snapshot.endingAnimation.style ||
          !_visualsEquivalent(
            _committedProjectionVisuals,
            snapshot.projectionVisuals,
          );
      if (remoteChanged) {
        _committedEndingAnimation = snapshot.endingAnimation.style;
        _committedProjectionVisuals = snapshot.projectionVisuals;
        _updateSettingsDirty();
        if (_settingsDirty) {
          _settingsConflict = true;
        }
      }
    } else {
      _applySettings(
        snapshot.endingAnimation.style,
        snapshot.projectionVisuals,
      );
    }
  }

  void _applyPlayback(PlaybackSnapshot playback) {
    _playbackStatus = playback.status;
    _positionMs = playback.positionMs;
    _durationMs = playback.durationMs;
    _speed = playback.speed;
    _playbackClock.capturePlayback(playback);
    final score = _scores.where((item) => item.id == playback.scoreId);
    if (score.isNotEmpty) _selectedScore = score.first;
    _syncPlaybackTicker();
  }

  void _applyLayout(DrumLayout layout) {
    _committedLayout = layout;
    _replaceLayoutDraft(layout);
    _layoutConflict = false;
  }

  void _replaceLayoutDraft(DrumLayout layout) {
    _layoutSchemaVersion = layout.schemaVersion;
    _layoutRevision = layout.revision;
    _pads = layout.pads.map((pad) => pad.copyWith()).toList();
    if (_pads.isNotEmpty && !_pads.any((pad) => pad.id == _selectedPadId)) {
      _selectedPadId = _pads.first.id;
    }
  }

  void _applySettings(
    String endingAnimation,
    ProjectionVisualSettings visuals,
  ) {
    _committedEndingAnimation = endingAnimation;
    _committedProjectionVisuals = visuals;
    _endingAnimation = endingAnimation;
    _projectionVisuals = visuals;
    _settingsDirty = false;
    _settingsConflict = false;
  }

  void _onRealtimeEvent(RealtimeEvent event) {
    switch (event) {
      case RealtimePlaybackEvent():
        _applyPlayback(event.playback);
      case RealtimeLayoutEvent():
        if (_layoutDirty) {
          if (_layoutsEquivalent(_currentLayout(), event.layout)) {
            _committedLayout = event.layout;
            _layoutRevision = event.layout.revision;
            _layoutDirty = false;
            _layoutConflict = false;
          } else if (event.layout.revision > _layoutRevision) {
            _committedLayout = event.layout;
            _layoutConflict = true;
            _lastError = '设备布局已更新；当前本地布局草稿仍保留，请确认后再保存。';
          }
        } else {
          _applyLayout(event.layout);
        }
      case RealtimeEndingAnimationEvent():
        if (_settingsDirty) {
          final remoteChanged =
              _committedEndingAnimation != event.settings.style;
          if (remoteChanged) {
            _committedEndingAnimation = event.settings.style;
            _updateSettingsDirty();
            if (_settingsDirty && _endingAnimation != event.settings.style) {
              _settingsConflict = true;
              _lastError = '设备设置已更新；当前本地设置草稿仍保留。';
            }
          }
        } else {
          _endingAnimation = event.settings.style;
          _committedEndingAnimation = event.settings.style;
        }
      case RealtimeProjectionVisualsEvent():
        if (_settingsDirty) {
          final remoteChanged = !_visualsEquivalent(
            _committedProjectionVisuals,
            event.settings,
          );
          if (remoteChanged) {
            _committedProjectionVisuals = event.settings;
            _updateSettingsDirty();
            if (_settingsDirty &&
                !_visualsEquivalent(_projectionVisuals, event.settings)) {
              _settingsConflict = true;
              _lastError = '设备设置已更新；当前本地设置草稿仍保留。';
            }
          }
        } else {
          _projectionVisuals = event.settings;
          _committedProjectionVisuals = event.settings;
        }
      case RealtimeClockPongEvent():
        break;
      case RealtimeNotesScheduledEvent():
        _scheduledNotes = event.window;
    }
    notifyListeners();
  }

  void _onRealtimeStatus(RealtimeConnectionStatus status) {
    final shouldRefresh =
        status == RealtimeConnectionStatus.connected &&
        _hasRealtimeConnected &&
        _connected;
    _realtimeStatus = status;
    if (status == RealtimeConnectionStatus.connected) {
      _hasRealtimeConnected = true;
    }
    notifyListeners();
    if (shouldRefresh) unawaited(refresh());
  }

  void _syncPlaybackTicker() {
    if (_playbackStatus != PlaybackStatus.playing) {
      _stopPlaybackTicker();
      return;
    }
    _playbackTicker ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (progress >= 1) {
        _positionMs = _durationMs.toDouble();
        _playbackStatus = PlaybackStatus.stopped;
        _capturePreviewPlayback();
        _stopPlaybackTicker();
      }
      notifyListeners();
    });
  }

  void _stopPlaybackTicker() {
    _playbackTicker?.cancel();
    _playbackTicker = null;
  }

  void _capturePreviewPlayback() {
    _playbackClock.capturePlayback(
      PlaybackSnapshot(
        status: _playbackStatus,
        scoreId: _selectedScore.id,
        durationMs: _durationMs,
        positionMs: _positionMs,
        anchorPositionMs: _positionMs,
        anchorClockMs: _playbackClock.nowMs,
        speed: _speed,
      ),
      serverAnchored: false,
    );
  }

  DrumLayout _currentLayout() {
    return DrumLayout(
      schemaVersion: _layoutSchemaVersion,
      revision: _layoutRevision,
      pads: List.unmodifiable(_pads),
    );
  }

  void _updateLayoutDirty() {
    final committed = _committedLayout;
    _layoutDirty =
        committed == null || !_layoutsEquivalent(_currentLayout(), committed);
    if (!_layoutDirty) _layoutConflict = false;
  }

  void _updateSettingsDirty() {
    _settingsDirty =
        _endingAnimation != _committedEndingAnimation ||
        !_visualsEquivalent(_projectionVisuals, _committedProjectionVisuals);
    if (!_settingsDirty) _settingsConflict = false;
  }

  String? _layoutValidationMessage(DrumLayout layout) {
    final issues = DrumLayoutValidator.validate(layout);
    if (issues.isEmpty) return null;
    final issue = issues.first;
    final pad = issue.padId == null ? '' : '（${issue.padId}）';
    return switch (issue.code) {
      LayoutValidationCode.unsupportedSchema => '布局协议版本不受支持',
      LayoutValidationCode.invalidRevision => '布局 revision 必须大于等于 1',
      LayoutValidationCode.invalidPadCount => '布局必须包含 1–64 个鼓面',
      LayoutValidationCode.duplicateNoteKey => '鼓面音名不能重复$pad',
      LayoutValidationCode.invalidNoteKey => '鼓面音名格式无效$pad',
      LayoutValidationCode.invalidPosition => '鼓面位置必须在画布范围内$pad',
      LayoutValidationCode.invalidRadius => '鼓面尺寸必须大于 0 且不超过 25%$pad',
      LayoutValidationCode.padOutsideCanvas => '鼓面不能超出画布边界$pad',
      LayoutValidationCode.invalidColor => '鼓面颜色格式无效$pad',
      LayoutValidationCode.invalidLabel => '鼓面标签长度无效$pad',
      LayoutValidationCode.invalidOctaveLabel => '音区标签长度无效$pad',
      LayoutValidationCode.invalidAudioAsset => '鼓面音频资源名长度无效$pad',
    };
  }

  bool _layoutsEquivalent(DrumLayout a, DrumLayout b) {
    if (a.schemaVersion != b.schemaVersion || a.pads.length != b.pads.length) {
      return false;
    }
    for (var index = 0; index < a.pads.length; index++) {
      final left = a.pads[index];
      final right = b.pads[index];
      if (left.noteKey != right.noteKey ||
          left.x != right.x ||
          left.y != right.y ||
          left.radius != right.radius ||
          left.colorHex != right.colorHex ||
          left.label != right.label ||
          left.octaveLabel != right.octaveLabel ||
          left.audioAsset != right.audioAsset) {
        return false;
      }
    }
    return true;
  }

  bool _visualsEquivalent(
    ProjectionVisualSettings a,
    ProjectionVisualSettings b,
  ) {
    return a.showPerformanceInfo == b.showPerformanceInfo &&
        a.approachRingWidth == b.approachRingWidth &&
        a.approachRingOpacity == b.approachRingOpacity &&
        a.lowPadScale == b.lowPadScale &&
        a.midPadScale == b.midPadScale &&
        a.highPadScale == b.highPadScale &&
        a.centerPadScale == b.centerPadScale;
  }

  void _beginCommand() {
    _commandRunning = true;
    _lastError = null;
    notifyListeners();
  }

  void _endCommand() {
    _commandRunning = false;
    notifyListeners();
  }

  String _displayEndpoint(String input) {
    final value = input.trim().replaceFirst(RegExp(r'/+$'), '');
    final candidate = value.contains('://') ? value : 'http://$value';
    final parsed = Uri.parse(candidate);
    return Uri(
      scheme: parsed.scheme,
      host: parsed.host,
      port: parsed.hasPort ? parsed.port : 8000,
    ).toString();
  }

  @override
  void dispose() {
    _stopPlaybackTicker();
    unawaited(_realtimeEventSubscription?.cancel() ?? Future<void>.value());
    unawaited(_realtimeStatusSubscription?.cancel() ?? Future<void>.value());
    unawaited(_realtimeRepository?.dispose() ?? Future<void>.value());
    super.dispose();
  }
}
