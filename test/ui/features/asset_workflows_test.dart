import 'package:eidolux/app/app_controller.dart';
import 'package:eidolux/ui/core/assets/app_assets.dart';
import 'package:eidolux/ui/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('场景、角色与导航素材均已打入 AssetBundle', () async {
    final assets = <String>[
      AppAssets.homeBackground,
      AppAssets.scoresBackground,
      AppAssets.practiceBackground,
      AppAssets.connectionBackground,
      AppAssets.companionBackground,
      AppAssets.profileBackground,
      AppAssets.catResting,
      AppAssets.catSad,
      AppAssets.catHappy,
      AppAssets.catIdle,
      AppAssets.catThinking,
      AppAssets.catSurprised,
      AppAssets.catSleeping,
      AppAssets.catApplauding,
      AppAssets.catCheering,
      AppAssets.catOnlySad,
      AppAssets.catOnlyHappy,
      AppAssets.catOnlyIdle,
      AppAssets.catOnlyThinking,
      AppAssets.catOnlySurprised,
      AppAssets.catOnlyExpecting,
      AppAssets.catOnlySleeping,
      AppAssets.catOnlyApplauding,
      for (var index = 0; index < 5; index++) ...[
        AppAssets.navigationIcon(index, selected: false),
        AppAssets.navigationIcon(index, selected: true),
      ],
    ];

    for (final path in assets) {
      final bytes = await rootBundle.load(path);
      expect(bytes.lengthInBytes, greaterThan(0), reason: path);
    }
  });

  testWidgets('首页蓝猫随播放状态切换且保持完整比例', (tester) async {
    final controller = AppController()..enterPreview();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => HomeScreen(controller: controller),
          ),
        ),
      ),
    );

    final idleFinder = find.byKey(
      const ValueKey('mascot:${AppAssets.catIdle}'),
    );
    expect(idleFinder, findsOneWidget);
    expect(tester.widget<Image>(idleFinder).fit, BoxFit.contain);
    expect(find.byKey(const Key('homeCompanionMessage')), findsOneWidget);
    expect(find.textContaining('蓝猫会一直陪着你'), findsOneWidget);

    await controller.togglePlayback();
    await tester.pumpAndSettle();

    final happyFinder = find.byKey(
      const ValueKey('mascot:${AppAssets.catHappy}'),
    );
    expect(happyFinder, findsOneWidget);
    expect(tester.widget<Image>(happyFinder).fit, BoxFit.contain);
    expect(find.textContaining('本次已完成'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await controller.stopPlayback();
    controller.dispose();
  });
}
