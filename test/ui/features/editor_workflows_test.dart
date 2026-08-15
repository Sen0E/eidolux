import 'package:eidolux/app/app_controller.dart';
import 'package:eidolux/ui/core/widgets/drum_layout_canvas.dart';
import 'package:eidolux/ui/features/layout_editor/layout_editor_screen.dart';
import 'package:eidolux/ui/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('鼓面页同时保留拖动画布和方向摇杆微调', (tester) async {
    final controller = AppController();
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_layoutApp(controller));
    final originalX = controller.pads.first.x;

    final canvas = tester.widget<DrumLayoutCanvas>(
      find.byType(DrumLayoutCanvas),
    );
    expect(canvas.editable, isTrue);
    final canvasRect = tester.getRect(find.byType(DrumLayoutCanvas));
    final buttonRect = tester.getRect(
      find.byKey(const Key('nudgeRightButton')),
    );
    expect(canvasRect.top, greaterThanOrEqualTo(0));
    expect(canvasRect.bottom, lessThan(844));
    expect(buttonRect.bottom, lessThan(844));
    await tester.tap(find.byKey(const Key('nudgeRightButton')));
    await tester.pump();
    expect(controller.pads.first.x, closeTo(originalX + .005, 1e-9));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('nudgeRightButton'))),
    );
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump(const Duration(milliseconds: 240));
    await gesture.up();
    await tester.pump();
    expect(controller.pads.first.x, greaterThan(originalX + .01));
  });

  testWidgets('鼓面编辑页在手机与宽屏尺寸均无布局异常', (tester) async {
    final controller = AppController();
    addTearDown(controller.dispose);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_layoutApp(controller));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('nudgeDownButton')), findsOneWidget);
    expect(find.byKey(const Key('padRadiusSlider')), findsOneWidget);
    expect(find.byKey(const Key('saveLayoutButton')), findsOneWidget);
    expect(find.byKey(const Key('resetLayoutButton')), findsOneWidget);
    expect(find.byKey(const Key('layoutScrollFallback')), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(1100, 820));
    await tester.pumpWidget(_layoutApp(controller));
    expect(find.byType(DrumLayoutCanvas), findsOneWidget);
    expect(find.byKey(const Key('nudgeRightButton')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('布局尺寸修改可以通过确认对话框放弃', (tester) async {
    final controller = AppController()..selectTab(3);
    addTearDown(controller.dispose);
    final originalRadius = controller.pads.first.radius;
    await tester.pumpWidget(_layoutApp(controller));

    await tester.drag(
      find.byKey(const Key('padRadiusSlider')),
      const Offset(80, 0),
    );
    await tester.pump();
    expect(controller.layoutDirty, isTrue);

    await tester.ensureVisible(find.byKey(const Key('discardLayoutButton')));
    await tester.tap(find.byKey(const Key('discardLayoutButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '放弃修改'));
    await tester.pumpAndSettle();

    expect(controller.layoutDirty, isFalse);
    expect(controller.pads.first.radius, originalRadius);
  });

  testWidgets('设置 Slider 只产生草稿，点击保存后才提交', (tester) async {
    final controller = AppController();
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_settingsApp(controller));

    expect(find.byKey(const Key('endingAnimationPreview')), findsOneWidget);
    await tester.tap(find.text('绚丽'));
    await tester.pumpAndSettle();
    expect(controller.endingAnimation, 'spectacular');

    await tester.scrollUntilVisible(
      find.byKey(const Key('lowPadScaleSlider')),
      300,
    );
    await tester.drag(
      find.byKey(const Key('lowPadScaleSlider')),
      const Offset(90, 0),
    );
    await tester.pump();
    expect(controller.settingsDirty, isTrue);

    await tester.scrollUntilVisible(
      find.byKey(const Key('saveSettingsButton')),
      400,
    );
    await tester.tap(find.byKey(const Key('saveSettingsButton')));
    await tester.pumpAndSettle();
    expect(controller.settingsDirty, isFalse);
  });
}

Widget _layoutApp(AppController controller) {
  return MaterialApp(
    home: Scaffold(
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => LayoutEditorScreen(controller: controller),
      ),
    ),
  );
}

Widget _settingsApp(AppController controller) {
  return MaterialApp(
    home: Scaffold(
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) =>
            SettingsScreen(controller: controller, onManageConnection: () {}),
      ),
    ),
  );
}
