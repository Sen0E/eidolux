import 'dart:async';

import 'package:eidolux/app/app_controller.dart';
import 'package:eidolux/domain/models/app_snapshot.dart';
import 'package:eidolux/domain/models/device_health.dart';
import 'package:eidolux/domain/models/drum_layout.dart';
import 'package:eidolux/domain/models/playback.dart';
import 'package:eidolux/domain/models/projection_settings.dart';
import 'package:eidolux/domain/models/realtime_event.dart';
import 'package:eidolux/domain/repositories/drum_next_repository.dart';
import 'package:eidolux/domain/repositories/endpoint_preferences_repository.dart';
import 'package:eidolux/domain/repositories/realtime_repository.dart';
import 'package:eidolux/domain/services/local_network_availability.dart';
import 'package:eidolux/domain/services/playback_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppController API 状态规则', () {
    test('连接后使用服务端 15 音布局替换预览布局', () async {
      final repository = _FakeRepository();
      final controller = AppController(repository);
      addTearDown(controller.dispose);

      expect(await controller.connect('192.168.1.129'), isTrue);

      expect(controller.connected, isTrue);
      expect(controller.previewMode, isFalse);
      expect(controller.endpoint, 'http://192.168.1.129:8000');
      expect(controller.layoutRevision, 16);
      expect(controller.pads, hasLength(15));
      expect(controller.pads.first.id, 'low_3_center');
      expect(controller.serviceVersion, '0.1.0');
    });

    test('切歌请求完成前不乐观更新选中乐谱', () async {
      final repository = _FakeRepository();
      final controller = AppController(repository);
      addTearDown(controller.dispose);
      await controller.connect('192.168.1.129');
      final target = controller.scores.last;

      final command = controller.selectScore(target);
      expect(controller.selectedScore.id, 'score-a');

      repository.completeScoreSelection(target.id);
      await command;
      expect(controller.selectedScore.id, target.id);
    });

    test('启动时读取保存地址，并恢复 REST 与实时连接', () async {
      final repository = _FakeRepository();
      final realtime = _FakeRealtimeRepository();
      final preferences = _FakeEndpointPreferences('192.168.1.129');
      final controller = AppController(repository, realtime, preferences);
      addTearDown(controller.dispose);

      expect(await controller.restoreSavedConnection(), isTrue);

      expect(controller.connected, isTrue);
      expect(realtime.connectedEndpoint, 'http://192.168.1.129:8000');
      expect(preferences.savedEndpoint, 'http://192.168.1.129:8000');
    });

    test('启动时当前网络不含历史设备网段则不发起连接', () async {
      final repository = _FakeRepository();
      final preferences = _FakeEndpointPreferences('192.168.1.129');
      final network = _FakeLocalNetworkAvailability(false);
      final controller = AppController(repository, null, preferences, network);
      addTearDown(controller.dispose);

      expect(await controller.restoreSavedConnection(), isFalse);

      expect(repository.initializeCalls, 0);
      expect(controller.connecting, isFalse);
      expect(controller.endpoint, 'http://192.168.1.129:8000');
    });

    test('实时播放事件更新控制器状态', () async {
      final repository = _FakeRepository();
      final realtime = _FakeRealtimeRepository();
      final controller = AppController(repository, realtime);
      addTearDown(controller.dispose);
      await controller.connect('192.168.1.129');

      realtime.emit(
        RealtimePlaybackEvent(
          sequence: 1,
          serverTimeMs: 100,
          playback: PlaybackSnapshot(
            status: PlaybackStatus.playing,
            scoreId: 'score-b',
            durationMs: 12000,
            positionMs: 3000,
            anchorPositionMs: 3000,
            anchorClockMs: 100,
            speed: 1,
          ),
        ),
      );
      await pumpEventQueue();

      expect(controller.playbackStatus, PlaybackStatus.playing);
      expect(controller.selectedScore.id, 'score-b');
      expect(controller.progress, greaterThanOrEqualTo(.25));
    });

    test('放弃布局修改会恢复最近一次权威布局', () {
      final controller = AppController();
      addTearDown(controller.dispose);
      final original = controller.pads.first;

      controller.movePad(original.id, .65, .65);
      expect(controller.layoutDirty, isTrue);

      controller.discardLayoutChanges();
      expect(controller.layoutDirty, isFalse);
      expect(controller.pads.first.x, original.x);
      expect(controller.pads.first.y, original.y);
    });

    test('方向微调按固定步长移动并遵守画布边界', () {
      final controller = AppController();
      addTearDown(controller.dispose);
      final selected = controller.pads.first;

      controller.nudgeSelectedPad(.005, -.005);

      expect(controller.pads.first.x, closeTo(selected.x + .005, 1e-9));
      expect(controller.pads.first.y, closeTo(selected.y - .005, 1e-9));
      controller.nudgeSelectedPad(-2, -2);
      expect(controller.pads.first.x, controller.pads.first.radius);
      expect(controller.pads.first.y, controller.pads.first.radius);
    });

    test('编辑期间收到远端布局会保留草稿并进入冲突状态', () async {
      final repository = _FakeRepository();
      final realtime = _FakeRealtimeRepository();
      final controller = AppController(repository, realtime);
      addTearDown(controller.dispose);
      await controller.connect('192.168.1.129');
      controller.movePad(controller.pads.first.id, .6, .6);

      final remote = _snapshot().layout.copyWith(
        revision: 17,
        pads: [
          _snapshot().layout.pads.first.copyWith(x: .4, y: .4),
          ..._snapshot().layout.pads.skip(1),
        ],
      );
      realtime.emit(
        RealtimeLayoutEvent(sequence: 2, serverTimeMs: 200, layout: remote),
      );
      await pumpEventQueue();

      expect(controller.layoutConflict, isTrue);
      expect(controller.pads.first.x, .6);
      controller.reloadRemoteLayout();
      expect(controller.layoutConflict, isFalse);
      expect(controller.layoutDirty, isFalse);
      expect(controller.pads.first.x, .4);
    });

    test('设置草稿支持四组倍率并可整体放弃', () {
      final controller = AppController();
      addTearDown(controller.dispose);

      controller.setLowPadScale(1.2);
      controller.setMidPadScale(1.3);
      controller.setHighPadScale(1.4);
      controller.setCenterPadScale(1.5);
      expect(controller.settingsDirty, isTrue);

      controller.discardSettingsChanges();
      expect(controller.settingsDirty, isFalse);
      expect(controller.lowPadScale, 1);
      expect(controller.centerPadScale, 1);
    });

    test('普通刷新不会把未变化的远端设置误报为冲突', () async {
      final repository = _FakeRepository();
      final controller = AppController(repository);
      addTearDown(controller.dispose);
      await controller.connect('192.168.1.129');
      controller.setLowPadScale(1.2);

      await controller.refresh();

      expect(controller.settingsDirty, isTrue);
      expect(controller.settingsConflict, isFalse);
      expect(controller.lowPadScale, 1.2);
    });

    test('设置编辑期间收到不同远端值会进入冲突状态', () async {
      final repository = _FakeRepository();
      final realtime = _FakeRealtimeRepository();
      final controller = AppController(repository, realtime);
      addTearDown(controller.dispose);
      await controller.connect('192.168.1.129');
      controller.setLowPadScale(1.2);

      realtime.emit(
        const RealtimeProjectionVisualsEvent(
          sequence: 3,
          serverTimeMs: 300,
          settings: ProjectionVisualSettings(
            showPerformanceInfo: false,
            approachRingWidth: 14,
            approachRingOpacity: .22,
            lowPadScale: .8,
            midPadScale: 1,
            highPadScale: 1,
            centerPadScale: 1,
          ),
        ),
      );
      await pumpEventQueue();

      expect(controller.settingsConflict, isTrue);
      expect(controller.lowPadScale, 1.2);
      controller.reloadRemoteSettings();
      expect(controller.lowPadScale, .8);
      expect(controller.settingsDirty, isFalse);
    });

    test('布局保存异常不会破坏本地草稿', () async {
      final repository = _FailingRepository(failLayout: true);
      final controller = AppController(repository);
      addTearDown(controller.dispose);
      await controller.connect('192.168.1.129');
      controller.movePad(controller.pads.first.id, .6, .6);

      expect(await controller.saveLayout(), isFalse);

      expect(controller.layoutDirty, isTrue);
      expect(controller.pads.first.x, .6);
    });

    test('投影视觉保存会提交完整倍率，部分失败时保留未完成草稿', () async {
      final repository = _FailingRepository(failVisuals: true);
      final controller = AppController(repository);
      addTearDown(controller.dispose);
      await controller.connect('192.168.1.129');
      controller.setEndingAnimation('spectacular');
      controller.setCenterPadScale(1.4);

      expect(await controller.saveSettings(), isFalse);

      expect(repository.savedVisuals?.centerPadScale, 1.4);
      expect(controller.settingsDirty, isTrue);
      expect(controller.centerPadScale, 1.4);
      expect(controller.lastError, contains('结束动画已保存'));
    });
  });
}

class _FakeEndpointPreferences implements EndpointPreferencesRepository {
  _FakeEndpointPreferences(this.savedEndpoint);

  String? savedEndpoint;

  @override
  Future<String?> readEndpoint() async => savedEndpoint;

  @override
  Future<void> saveEndpoint(String endpoint) async {
    savedEndpoint = endpoint;
  }

  @override
  Future<void> clearEndpoint() async {
    savedEndpoint = null;
  }
}

class _FakeLocalNetworkAvailability implements LocalNetworkAvailability {
  _FakeLocalNetworkAvailability(this.available);

  final bool available;

  @override
  Future<bool> containsEndpointSegment(String endpoint) async => available;
}

class _FakeRealtimeRepository implements RealtimeRepository {
  final _events = StreamController<RealtimeEvent>.broadcast();
  final _statuses = StreamController<RealtimeConnectionStatus>.broadcast();
  String? connectedEndpoint;

  @override
  final PlaybackClock playbackClock = PlaybackClock();

  void emit(RealtimeEvent event) => _events.add(event);

  @override
  Stream<RealtimeConnectionStatus> get connectionStates => _statuses.stream;

  @override
  Stream<RealtimeEvent> get events => _events.stream;

  @override
  Future<void> connect(String endpoint) async {
    connectedEndpoint = endpoint;
    _statuses.add(RealtimeConnectionStatus.connected);
  }

  @override
  Future<void> disconnect() async {
    _statuses.add(RealtimeConnectionStatus.disconnected);
  }

  @override
  Future<void> dispose() async {
    await _events.close();
    await _statuses.close();
  }
}

class _FakeRepository implements DrumNextRepository {
  Completer<PlaybackSnapshot>? _selection;
  ProjectionVisualSettings? savedVisuals;
  int initializeCalls = 0;

  void completeScoreSelection(String scoreId) {
    _selection?.complete(_playback(scoreId));
  }

  @override
  Future<AppSnapshot> initialize(String endpoint) async {
    initializeCalls++;
    return _snapshot();
  }

  @override
  Future<AppSnapshot> refresh() async => _snapshot();

  @override
  Future<PlaybackSnapshot> selectScore(String scoreId) {
    _selection = Completer<PlaybackSnapshot>();
    return _selection!.future;
  }

  @override
  Future<DrumLayout> saveLayout(DrumLayout layout) async {
    return layout.copyWith(revision: layout.revision + 1);
  }

  @override
  Future<DrumLayout> resetLayout() async => _snapshot().layout;

  @override
  Future<EndingAnimationSettings> saveEndingAnimation(String style) async {
    return EndingAnimationSettings(style: style);
  }

  @override
  Future<ProjectionVisualSettings> saveProjectionVisuals(
    ProjectionVisualSettings settings,
  ) async {
    savedVisuals = settings;
    return settings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _FailingRepository extends _FakeRepository {
  _FailingRepository({this.failLayout = false, this.failVisuals = false});

  final bool failLayout;
  final bool failVisuals;

  @override
  Future<DrumLayout> saveLayout(DrumLayout layout) {
    if (failLayout) throw StateError('layout failed');
    return super.saveLayout(layout);
  }

  @override
  Future<ProjectionVisualSettings> saveProjectionVisuals(
    ProjectionVisualSettings settings,
  ) {
    savedVisuals = settings;
    if (failVisuals) throw StateError('visuals failed');
    return super.saveProjectionVisuals(settings);
  }
}

AppSnapshot _snapshot() {
  const scores = [
    ScoreSummary(id: 'score-a', title: '乐谱 A', durationMs: 10000, noteCount: 8),
    ScoreSummary(
      id: 'score-b',
      title: '乐谱 B',
      durationMs: 12000,
      noteCount: 10,
    ),
  ];
  final pads = List.generate(
    15,
    (index) => LayoutPad(
      noteKey: index == 0
          ? 'low_3_center'
          : index <= 7
          ? 'low_$index'
          : 'mid_${index - 7}',
      x: .5,
      y: .5,
      radius: .06,
      colorHex: '#45A3FF',
      label: '${index + 1}',
      octaveLabel: 'M',
      audioAsset: 'pad.wav',
    ),
  );
  return AppSnapshot(
    health: const DeviceHealth(status: 'ok', version: '0.1.0'),
    playback: _playback('score-a'),
    scores: scores,
    layout: DrumLayout(schemaVersion: 1, revision: 16, pads: pads),
    endingAnimation: const EndingAnimationSettings(style: 'calm'),
    projectionVisuals: const ProjectionVisualSettings(
      showPerformanceInfo: false,
      approachRingWidth: 14,
      approachRingOpacity: .22,
      lowPadScale: 1,
      midPadScale: 1,
      highPadScale: 1,
      centerPadScale: 1,
    ),
  );
}

PlaybackSnapshot _playback(String scoreId) {
  return PlaybackSnapshot(
    status: PlaybackStatus.stopped,
    scoreId: scoreId,
    durationMs: 10000,
    positionMs: 0,
    anchorPositionMs: 0,
    anchorClockMs: 0,
    speed: 1,
  );
}
