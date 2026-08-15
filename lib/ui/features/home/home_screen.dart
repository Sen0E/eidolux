import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/assets/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_page_header.dart';
import '../../core/widgets/app_status_pill.dart';
import '../../core/widgets/mascot_image.dart';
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
            AppPageHeader(
              title: '影光灵宠',
              subtitle: '以乐养心 · 以光伴学',
              trailing: AppStatusPill(
                icon: !controller.connected
                    ? Icons.visibility_outlined
                    : controller.realtimeConnected
                    ? Icons.check_circle_rounded
                    : controller.realtimeReconnecting
                    ? Icons.sync_rounded
                    : Icons.lan_outlined,
                label: !controller.connected
                    ? '界面预览'
                    : controller.realtimeConnected
                    ? '设备在线'
                    : controller.realtimeReconnecting
                    ? '实时重连中'
                    : '设备已连接',
                active: controller.connected,
              ),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.jadeMist.withValues(alpha: .68),
                  border: const Border(
                    left: BorderSide(color: AppColors.jade, width: 3),
                    top: BorderSide(color: AppColors.outline),
                    bottom: BorderSide(color: AppColors.outline),
                  ),
                ),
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
    final mascot = _mascotFor(controller);
    final greeting = switch (controller.playbackStatus) {
      PlaybackStatus.playing => '正在陪你练习',
      PlaybackStatus.paused => '稍作休息，再继续',
      PlaybackStatus.stopped => '晨安，知音',
    };
    final companionMessage = switch (controller.playbackStatus) {
      PlaybackStatus.playing =>
        '本次已完成 ${(controller.progress * 100).round()}% · 继续保持均匀的节奏',
      PlaybackStatus.paused => '进度已经为你保留 · 准备好后随时继续',
      PlaybackStatus.stopped => '今天也从喜欢的旋律开始 · 蓝猫会一直陪着你',
    };
    return SizedBox(
      height: 342,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 34, 12, 5),
                  child: MascotImage(
                    assetPath: mascot,
                    semanticLabel: '影光灵宠蓝猫当前状态',
                    alignment: Alignment.bottomCenter,
                  ),
                ),
                Positioned(
                  left: 4,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                    decoration: BoxDecoration(
                      color: AppColors.paperElevated.withValues(alpha: .72),
                      border: const Border(
                        left: BorderSide(color: AppColors.gold, width: 3),
                      ),
                    ),
                    child: Text(greeting),
                  ),
                ),
              ],
            ),
          ),
          Container(
            key: const Key('homeCompanionMessage'),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.fromLTRB(11, 9, 12, 9),
            decoration: BoxDecoration(
              color: AppColors.paperElevated.withValues(alpha: .78),
              border: Border(
                left: const BorderSide(color: AppColors.jade, width: 3),
                top: BorderSide(color: AppColors.outline.withValues(alpha: .8)),
                bottom: BorderSide(
                  color: AppColors.outline.withValues(alpha: .8),
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: AppColors.gold,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      companionMessage,
                      key: ValueKey(controller.playbackStatus),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.jadeDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _mascotFor(AppController controller) {
    if (controller.lastError != null) return AppAssets.catSad;
    if (controller.commandRunning) return AppAssets.catSurprised;
    return switch (controller.playbackStatus) {
      PlaybackStatus.playing when controller.progress >= .98 =>
        AppAssets.catCheering,
      PlaybackStatus.playing => AppAssets.catHappy,
      PlaybackStatus.paused => AppAssets.catThinking,
      PlaybackStatus.stopped => AppAssets.catIdle,
    };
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
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _SummaryMetric(
                    icon: Icons.graphic_eq_rounded,
                    value: '${score.noteCount}',
                    label: '音符',
                  ),
                ),
                const VerticalDivider(width: 16),
                Expanded(
                  child: _SummaryMetric(
                    icon: Icons.schedule_rounded,
                    value: durationLabel,
                    label: '时长',
                  ),
                ),
                const VerticalDivider(width: 16),
                Expanded(
                  child: _SummaryMetric(
                    icon: Icons.speed_rounded,
                    value: '${controller.speed}×',
                    label: '速度',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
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

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: AppColors.jade),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
