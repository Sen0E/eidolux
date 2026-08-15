import 'package:eidolux/app/app.dart';
import 'package:eidolux/app/app_controller.dart';
import 'package:eidolux/ui/core/assets/app_assets.dart';
import 'package:eidolux/ui/core/widgets/drum_layout_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('默认空灵鼓布局包含 15 个唯一音位', () {
    final controller = AppController();
    addTearDown(controller.dispose);

    expect(controller.pads, hasLength(15));
    expect(controller.pads.map((pad) => pad.id).toSet(), hasLength(15));
    expect(
      controller.pads.map((pad) => pad.label),
      containsAll(<String>['1', '8', '15']),
    );
    expect(controller.selectedPadId, 'mid_1_center');
  });

  testWidgets('首次启动展示设备连接入口，并可进入界面预览', (tester) async {
    _setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(const EidoluxApp(autoConnect: false));

    expect(find.text('连接设备'), findsWidgets);
    expect(find.byKey(const Key('endpointField')), findsOneWidget);
    expect(find.byKey(const Key('previewButton')), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey('sceneBackground:${AppAssets.connectionBackground}'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSize(
        find.byKey(
          const ValueKey('sceneBackground:${AppAssets.connectionBackground}'),
        ),
      ),
      const Size(390, 844),
    );
    expect(
      find.byKey(const ValueKey('mascot:${AppAssets.catIdle}')),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('endpointField')), '');
    await tester.tap(find.byKey(const Key('connectButton')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('mascot:${AppAssets.catSad}')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('previewButton')));
    await tester.pumpAndSettle();

    expect(find.text('今日练习'), findsOneWidget);
    expect(find.text('界面预览'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机布局可切换曲库并开始练习', (tester) async {
    _setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(const EidoluxApp(startInPreview: true));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byKey(const ValueKey('navigationIcon:0:true')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sceneBackground:${AppAssets.homeBackground}')),
      findsOneWidget,
    );
    expect(
      tester.getSize(
        find.byKey(
          const ValueKey('sceneBackground:${AppAssets.homeBackground}'),
        ),
      ),
      const Size(390, 844),
    );
    await tester.tap(find.byKey(const Key('navScores')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scoreList')), findsOneWidget);
    expect(find.byKey(const ValueKey('navigationIcon:1:true')), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey('sceneBackground:${AppAssets.scoresBackground}'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('选择并播放青花瓷'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('practicePageHeader')), findsOneWidget);
    expect(find.text('15 音空灵鼓'), findsOneWidget);
    expect(find.byKey(const Key('playPauseButton')), findsOneWidget);
    final practiceWorkspace = find.byKey(const Key('practiceWorkspace'));
    expect(practiceWorkspace, findsOneWidget);
    expect(
      find.descendant(
        of: practiceWorkspace,
        matching: find.byType(DrumLayoutCanvas),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: practiceWorkspace,
        matching: find.byKey(const Key('nextNoteCue')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: practiceWorkspace,
        matching: find.byKey(const Key('practiceStageStats')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: practiceWorkspace,
        matching: find.byKey(const Key('practiceTransport')),
      ),
      findsOneWidget,
    );
    final mascotSlot = find.byKey(const Key('practiceMascotSlot'));
    final companionPanel = find.byKey(const Key('practiceCompanionPanel'));
    expect(mascotSlot, findsOneWidget);
    expect(tester.getSize(mascotSlot), const Size(174, 140));
    expect(
      tester.getRect(find.byType(DrumLayoutCanvas)).bottom,
      lessThanOrEqualTo(tester.getRect(companionPanel).top),
    );
    expect(
      tester.getRect(companionPanel).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('practiceTransport'))).top,
      ),
    );
    final playButtonRect = tester.getRect(
      find.byKey(const Key('playPauseButton')),
    );
    final practiceNavigationTop = tester
        .getRect(find.byType(NavigationBar))
        .top;
    expect(playButtonRect.bottom, lessThan(practiceNavigationTop));
    final drum = tester.widget<DrumLayoutCanvas>(find.byType(DrumLayoutCanvas));
    expect(drum.pads, hasLength(15));
    expect(drum.viewMode, DrumViewMode.perspective);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机鼓面页全部编辑控件无需滚动即可见', (tester) async {
    _setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(const EidoluxApp(startInPreview: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('navLayout')));
    await tester.pumpAndSettle();

    final canvasRect = tester.getRect(find.byType(DrumLayoutCanvas));
    final calibrationRect = tester.getRect(
      find.byKey(const Key('layoutCalibrationStage')),
    );
    final editorDrum = tester.widget<DrumLayoutCanvas>(
      find.byType(DrumLayoutCanvas),
    );
    expect(editorDrum.viewMode, DrumViewMode.flat);
    final nudgeRect = tester.getRect(find.byKey(const Key('nudgeRightButton')));
    final nudgeSurfaceRect = tester.getRect(
      find.byKey(const Key('layoutNudgePadSurface')),
    );
    final coordinatesRect = tester.getRect(
      find.byKey(const Key('selectedPadCoordinates')),
    );
    final sliderRect = tester.getRect(find.byKey(const Key('padRadiusSlider')));
    final saveRect = tester.getRect(find.byKey(const Key('saveLayoutButton')));
    final resetRect = tester.getRect(
      find.byKey(const Key('resetLayoutButton')),
    );
    final navigationTop = tester.getRect(find.byType(NavigationBar)).top;
    final layoutWorkspace = find.byKey(const Key('layoutWorkspace'));
    expect(layoutWorkspace, findsOneWidget);
    expect(find.byKey(const Key('layoutCalibrationStage')), findsOneWidget);
    for (final control in [
      find.byType(DrumLayoutCanvas),
      find.byKey(const Key('layoutNudgePadSurface')),
      find.byKey(const Key('padRadiusSlider')),
      find.byKey(const Key('saveLayoutButton')),
    ]) {
      expect(
        find.descendant(of: layoutWorkspace, matching: control),
        findsOneWidget,
      );
    }
    expect(canvasRect.top, greaterThanOrEqualTo(0));
    expect(canvasRect.bottom, lessThan(navigationTop));
    expect(nudgeRect.bottom, lessThan(navigationTop));
    expect(nudgeSurfaceRect.width, greaterThan(nudgeSurfaceRect.height * 1.8));
    expect(coordinatesRect.bottom, lessThan(canvasRect.top));
    expect(nudgeSurfaceRect.top, greaterThanOrEqualTo(calibrationRect.bottom));
    expect(
      nudgeSurfaceRect.top - calibrationRect.bottom,
      lessThanOrEqualTo(36),
    );
    expect(sliderRect.bottom, lessThan(navigationTop));
    expect(saveRect.bottom, lessThan(navigationTop));
    expect(resetRect.bottom, lessThan(navigationTop));
    expect(find.byKey(const Key('layoutScrollFallback')), findsNothing);
    expect(find.textContaining('画布拖动'), findsNothing);
    expect(find.textContaining('方向摇杆'), findsNothing);
    expect(find.text('边看鼓面边微调'), findsNothing);
    expect(find.textContaining('单击 0.5%'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏使用侧栏且设置页保持可操作', (tester) async {
    _setViewport(tester, const Size(760, 960));
    await tester.pumpWidget(const EidoluxApp(startInPreview: true));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    final wideBackground = find.byKey(
      const ValueKey('sceneBackground:${AppAssets.homeBackground}'),
    );
    expect(tester.getSize(wideBackground), const Size(760, 960));
    final wideBackgroundImage = find.descendant(
      of: wideBackground,
      matching: find.byType(Image),
    );
    expect(tester.widget<Image>(wideBackgroundImage).fit, BoxFit.cover);

    await tester.tap(find.byKey(const ValueKey('navigationIcon:4:false')));
    await tester.pumpAndSettle();
    expect(find.text('投影视觉'), findsOneWidget);
    expect(find.byKey(const Key('saveSettingsButton')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('紧凑宽度与较大字体不产生布局异常', (tester) async {
    _setViewport(tester, const Size(360, 800));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const EidoluxApp(startInPreview: true));
    await tester.pumpAndSettle();

    expect(find.text('影光灵宠'), findsOneWidget);
    await tester.tap(find.byKey(const Key('navPractice')));
    await tester.pumpAndSettle();
    expect(find.text('15 音空灵鼓'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetDevicePixelRatio();
    tester.view.resetPhysicalSize();
  });
}
