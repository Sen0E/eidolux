import 'package:flutter/material.dart';

import '../ui/core/theme/app_colors.dart';
import '../ui/core/widgets/app_background.dart';
import '../ui/features/home/home_screen.dart';
import '../ui/features/layout_editor/layout_editor_screen.dart';
import '../ui/features/practice/practice_screen.dart';
import '../ui/features/scores/scores_screen.dart';
import '../ui/features/settings/settings_screen.dart';
import 'app_controller.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.onManageConnection,
  });

  final AppController controller;
  final VoidCallback onManageConnection;

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      key: Key('navHome'),
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: '首页',
    ),
    NavigationDestination(
      key: Key('navScores'),
      icon: Icon(Icons.library_music_outlined),
      selectedIcon: Icon(Icons.library_music_rounded),
      label: '曲库',
    ),
    NavigationDestination(
      key: Key('navPractice'),
      icon: Icon(Icons.play_circle_outline),
      selectedIcon: Icon(Icons.play_circle_fill_rounded),
      label: '练习',
    ),
    NavigationDestination(
      key: Key('navLayout'),
      icon: Icon(Icons.blur_circular_outlined),
      selectedIcon: Icon(Icons.blur_circular_rounded),
      label: '鼓面',
    ),
    NavigationDestination(
      key: Key('navSettings'),
      icon: Icon(Icons.tune_outlined),
      selectedIcon: Icon(Icons.tune_rounded),
      label: '设置',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(controller: controller),
      ScoresScreen(controller: controller),
      PracticeScreen(controller: controller),
      LayoutEditorScreen(controller: controller),
      SettingsScreen(
        controller: controller,
        onManageConnection: onManageConnection,
      ),
    ];
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (controller.lastError case final message?)
                MaterialBanner(
                  content: Text(message),
                  leading: const Icon(
                    Icons.sync_problem_outlined,
                    color: AppColors.cinnabar,
                  ),
                  backgroundColor: AppColors.paperElevated,
                  actions: [
                    TextButton(
                      onPressed: controller.clearError,
                      child: const Text('知道了'),
                    ),
                  ],
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final useRail = constraints.maxWidth >= 600;
                    final content = IndexedStack(
                      index: controller.tabIndex,
                      children: pages,
                    );
                    if (!useRail) return content;
                    return Row(
                      children: [
                        NavigationRail(
                          selectedIndex: controller.tabIndex,
                          onDestinationSelected: controller.selectTab,
                          backgroundColor: AppColors.paperElevated.withValues(
                            alpha: .96,
                          ),
                          labelType: constraints.maxWidth >= 840
                              ? NavigationRailLabelType.all
                              : NavigationRailLabelType.selected,
                          leading: const Padding(
                            padding: EdgeInsets.only(top: 12, bottom: 18),
                            child: CircleAvatar(
                              backgroundColor: AppColors.jade,
                              foregroundColor: AppColors.white,
                              child: Icon(Icons.spa_outlined),
                            ),
                          ),
                          destinations: _destinations
                              .map(
                                (item) => NavigationRailDestination(
                                  icon: item.icon,
                                  selectedIcon: item.selectedIcon,
                                  label: Text(item.label),
                                ),
                              )
                              .toList(),
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: content),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          if (MediaQuery.sizeOf(context).width >= 600) {
            return const SizedBox.shrink();
          }
          return NavigationBar(
            selectedIndex: controller.tabIndex,
            onDestinationSelected: controller.selectTab,
            destinations: _destinations,
          );
        },
      ),
    );
  }
}
