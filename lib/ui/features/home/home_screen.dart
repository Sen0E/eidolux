import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/asset_placeholder.dart';
import '../../core/widgets/responsive_content.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  String _duration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final score = controller.selectedScore;
    return SingleChildScrollView(
      key: const PageStorageKey('homeScroll'),
      child: ResponsiveContent(
        maxWidth: 860,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '影光灵宠',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '以乐养心 · 以光伴学',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                _StatusBadge(
                  connected: controller.connected,
                  realtimeConnected: controller.realtimeConnected,
                  reconnecting: controller.realtimeReconnecting,
                ),
              ],
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 680;
                final visual = _HeroVisual(controller: controller);
                final summary = _ScoreSummary(
                  controller: controller,
                  durationLabel: _duration(score.duration),
                );
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: visual),
                      const SizedBox(width: 16),
                      Expanded(flex: 5, child: summary),
                    ],
                  );
                }
                return Column(
                  children: [visual, const SizedBox(height: 16), summary],
                );
              },
            ),
            const SizedBox(height: 16),
            if (controller.previewMode)
              AppCard(
                color: AppColors.jadeMist.withValues(alpha: .85),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.visibility_outlined, color: AppColors.jade),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text('当前为界面预览模式。乐谱与播放状态仅用于演示交互，连接设备后将由服务端数据替换。'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroVisual extends StatelessWidget {
  const _HeroVisual({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 284,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const AssetPlaceholder(
            type: AssetPlaceholderType.background,
            aspectRatio: 1.35,
            label: '首页主视觉占位',
          ),
          Align(
            alignment: const Alignment(0, .30),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: const AssetPlaceholder(
                type: AssetPlaceholderType.mascot,
                label: '品牌角色占位',
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 16,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.paperElevated.withValues(alpha: .9),
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Text('晨安，知音'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreSummary extends StatelessWidget {
  const _ScoreSummary({required this.controller, required this.durationLabel});

  final AppController controller;
  final String durationLabel;

  @override
  Widget build(BuildContext context) {
    final score = controller.selectedScore;
    final statusText = switch (controller.playbackStatus) {
      PlaybackStatus.playing => '正在播放',
      PlaybackStatus.paused => '已暂停',
      PlaybackStatus.stopped => '待开始',
    };
    final buttonText = switch (controller.playbackStatus) {
      PlaybackStatus.playing => '进入练习',
      PlaybackStatus.paused => '继续练习',
      PlaybackStatus.stopped => '开始练习',
    };
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.music_note_rounded, color: AppColors.jade),
              const SizedBox(width: 8),
              Text('今日练习', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text(
                statusText,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.jade),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(score.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(
            '${score.noteCount} 个音符  ·  $durationLabel  ·  ${controller.speed}×',
          ),
          const SizedBox(height: 22),
          LinearProgressIndicator(
            value: controller.progress,
            minHeight: 7,
            borderRadius: BorderRadius.circular(99),
            color: AppColors.jade,
            backgroundColor: AppColors.paperDeep,
          ),
          const SizedBox(height: 8),
          Text(
            '练习进度 ${(controller.progress * 100).round()}%',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('homePracticeButton'),
            onPressed: controller.commandRunning
                ? null
                : () async {
                    if (controller.playbackStatus != PlaybackStatus.playing) {
                      await controller.togglePlayback();
                    }
                    controller.selectTab(2);
                  },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(buttonText),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => controller.selectTab(1),
            child: const Text('选择其他乐谱'),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.connected,
    required this.realtimeConnected,
    required this.reconnecting,
  });

  final bool connected;
  final bool realtimeConnected;
  final bool reconnecting;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: connected ? AppColors.jadeMist : AppColors.paperDeep,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: connected ? AppColors.jadeSoft : AppColors.outline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              connected ? Icons.check_circle : Icons.visibility_outlined,
              size: 15,
              color: connected ? AppColors.jade : AppColors.inkSoft,
            ),
            const SizedBox(width: 5),
            Text(
              !connected
                  ? '界面预览'
                  : realtimeConnected
                  ? '设备在线'
                  : reconnecting
                  ? '实时重连中'
                  : '设备已连接',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
