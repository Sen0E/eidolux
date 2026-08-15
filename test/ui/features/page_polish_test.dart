import 'package:eidolux/app/app.dart';
import 'package:eidolux/ui/core/assets/app_assets.dart';
import 'package:eidolux/ui/core/widgets/asset_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('连接页在紧凑宽度下保持表单和安全提示可用', (tester) async {
    _setViewport(tester, const Size(360, 800));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const EidoluxApp(autoConnect: false));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('endpointField')), findsOneWidget);
    expect(find.byKey(const Key('connectButton')), findsOneWidget);
    expect(find.text('仅限可信局域网使用'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('各页面展示与业务状态一致的内容和场景素材', (tester) async {
    _setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(const EidoluxApp(startInPreview: true));
    await tester.pumpAndSettle();

    expect(find.text('音符'), findsOneWidget);
    expect(find.text('时长'), findsOneWidget);
    expect(find.text('速度'), findsOneWidget);
    expect(find.byKey(const Key('homeCompanionMessage')), findsOneWidget);

    await tester.tap(find.byKey(const Key('navScores')));
    await tester.pumpAndSettle();
    expect(find.text('4 首'), findsOneWidget);
    expect(find.byKey(const Key('scoreCompanionStrip')), findsOneWidget);
    expect(find.byKey(const Key('scoreResultsMotion')), findsOneWidget);
    expect(find.byKey(const ValueKey('scoreIdentity-1')), findsOneWidget);
    expect(find.byType(AssetPlaceholder), findsNothing);
    await tester.enterText(find.byType(TextField), '不存在的乐谱');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('mascot:${AppAssets.catOnlyThinking}')),
      findsOneWidget,
    );
    expect(find.text('没有找到“不存在的乐谱”'), findsOneWidget);

    await tester.tap(find.byKey(const Key('navPractice')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('mascot:${AppAssets.catOnlyExpecting}')),
      findsOneWidget,
    );
    final playBottom = tester
        .getRect(find.byKey(const Key('playPauseButton')))
        .bottom;
    final navigationTop = tester.getRect(find.byType(NavigationBar)).top;
    expect(playBottom, lessThan(navigationTop));

    await tester.tap(find.byKey(const Key('navLayout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('layoutCalibrationStage')), findsOneWidget);

    await tester.tap(find.byKey(const Key('navSettings')));
    await tester.pumpAndSettle();
    expect(find.text('设备连接'), findsOneWidget);
    expect(find.text('结束动画'), findsOneWidget);
    expect(find.text('投影视觉'), findsOneWidget);
    expect(find.text('音区比例'), findsOneWidget);
    expect(find.byKey(const Key('settingsCompanionStrip')), findsOneWidget);
    expect(find.byKey(const Key('endingAnimationPreview')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('五个主页面在紧凑宽度与 1.3 倍文字下无溢出', (tester) async {
    _setViewport(tester, const Size(360, 800));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const EidoluxApp(startInPreview: true));
    await tester.pumpAndSettle();

    for (final key in const [
      Key('navScores'),
      Key('navPractice'),
      Key('navLayout'),
      Key('navSettings'),
      Key('navHome'),
    ]) {
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: key.toString());
    }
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
