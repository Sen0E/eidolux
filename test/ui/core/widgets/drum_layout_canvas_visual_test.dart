import 'package:eidolux/app/app_controller.dart';
import 'package:eidolux/ui/core/widgets/drum_coordinate_mapper.dart';
import 'package:eidolux/ui/core/widgets/drum_layout_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('新版鼓面保留 API 坐标选音并完成短促反馈动画', (tester) async {
    final controller = AppController();
    addTearDown(controller.dispose);
    final target = controller.pads[1];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox.square(
              dimension: 400,
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => DrumLayoutCanvas(
                  pads: controller.pads,
                  selectedPadId: controller.selectedPadId,
                  onPadSelected: controller.selectPad,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('drumSurface')), findsOneWidget);
    final canvasRect = tester.getRect(find.byType(DrumLayoutCanvas));
    final normalized = DrumCoordinateMapper.projectionToCanvas(
      Offset(target.x, target.y),
      canvasAspectRatio: 1,
    );
    await tester.tapAt(
      canvasRect.topLeft +
          Offset(
            normalized.dx * canvasRect.width,
            normalized.dy * canvasRect.height,
          ),
    );
    await tester.pump();

    expect(controller.selectedPadId, target.id);
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('练习透视鼓面仍按投影坐标准确选音', (tester) async {
    final controller = AppController();
    addTearDown(controller.dispose);
    final target = controller.pads[1];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              height: 336,
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => DrumLayoutCanvas(
                  pads: controller.pads,
                  selectedPadId: controller.selectedPadId,
                  viewMode: DrumViewMode.perspective,
                  onPadSelected: controller.selectPad,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final canvasRect = tester.getRect(find.byType(DrumLayoutCanvas));
    final normalized = DrumCoordinateMapper.projectionToCanvas(
      Offset(target.x, target.y),
      canvasAspectRatio: 1,
    );
    const yScale = .70;
    const depthFactor = .075;
    final surfaceTop =
        (canvasRect.height - canvasRect.width * (yScale + depthFactor)) / 2;
    await tester.tapAt(
      canvasRect.topLeft +
          Offset(
            normalized.dx * canvasRect.width,
            surfaceTop + normalized.dy * canvasRect.width * yScale,
          ),
    );
    await tester.pump();

    expect(controller.selectedPadId, target.id);
    expect(tester.takeException(), isNull);
  });
}
