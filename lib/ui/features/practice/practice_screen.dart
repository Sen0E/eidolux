import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/assets/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_page_header.dart';
import '../../core/widgets/app_status_pill.dart';
import '../../core/widgets/drum_layout_canvas.dart';
import '../../core/widgets/mascot_image.dart';
import '../../core/widgets/responsive_content.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key, required this.controller});

  final AppController controller;

  String _time(Duration duration) =>
      '${duration.inMinutes.toString().padLeft(2, '0')}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final duration = controller.selectedScore.duration;
    final position = Duration(
      milliseconds: (duration.inMilliseconds * controller.progress).round(),
    );
    return SingleChildScrollView(
      key: const PageStorageKey('practiceScroll'),
      child: ResponsiveContent(
        maxWidth: 960,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              key: const Key('practicePageHeader'),
              title: '练习',
              subtitle: controller.selectedScore.title,
              trailing: _SpeedChip(controller: controller),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.paperElevated.withValues(alpha: .5),
                border: const Border(
                  top: BorderSide(color: AppColors.outline),
                  bottom: BorderSide(color: AppColors.outline),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    _time(position),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Expanded(
                    child: Slider(
                      key: const Key('practiceProgress'),
                      value: controller.progress,
                      onChanged: controller.commandRunning
                          ? null
                          : controller.setProgress,
                      onChangeEnd: controller.commandRunning
                          ? null
                          : controller.seekTo,
                    ),
                  ),
                  Text(
                    _time(duration),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                final canvas = _DrumPanel(controller: controller);
                final controls = _PracticeControls(
                  controller: controller,
                  compact: !wide,
                );
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: canvas),
                      const SizedBox(width: 20),
                      SizedBox(width: 270, child: controls),
                    ],
                  );
                }
                return Column(
                  children: [canvas, const SizedBox(height: 16), controls],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DrumPanel extends StatelessWidget {
  const _DrumPanel({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final nextNote = controller.nextScheduledNote;
    final highlightedPadId = controller.practiceHighlightedPadId;
    LayoutPad? nextPad;
    if (nextNote != null) {
      for (final pad in controller.pads) {
        if (pad.noteKey == nextNote.noteKey) {
          nextPad = pad;
          break;
        }
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 2, 4, 10),
            child: Row(
              children: [
                Icon(
                  Icons.blur_circular_rounded,
                  size: 19,
                  color: AppColors.gold,
                ),
                SizedBox(width: 8),
                Expanded(child: Text('15 音空灵鼓')),
                Flexible(
                  child: Text('中心 1 · 内环 7 · 外环 7', textAlign: TextAlign.end),
                ),
              ],
            ),
          ),
          DrumLayoutCanvas(
            pads: controller.pads,
            selectedPadId: highlightedPadId,
            onPadSelected: controller.selectPad,
            lowPadScale: controller.lowPadScale,
            midPadScale: controller.midPadScale,
            highPadScale: controller.highPadScale,
            centerPadScale: controller.centerPadScale,
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Row(
              key: ValueKey(highlightedPadId),
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.touch_app_outlined,
                  size: 18,
                  color: AppColors.gold,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    nextPad != null
                        ? '下一音  ·  ${nextPad.label} ${nextPad.octaveLabel}'
                        : controller.connected
                        ? '等待下一组实时音符…'
                        : '当前选中：${controller.selectedPadId} · 预览模式',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PracticeControls extends StatelessWidget {
  const _PracticeControls({required this.controller, required this.compact});

  final AppController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final playing = controller.playbackStatus == PlaybackStatus.playing;
    final paused = controller.playbackStatus == PlaybackStatus.paused;
    final mascot = playing
        ? controller.nextScheduledNote == null
              ? AppAssets.catHappy
              : AppAssets.catApplauding
        : paused
        ? AppAssets.catResting
        : AppAssets.catSurprised;
    if (compact) {
      return AppCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 76,
                  height: 54,
                  child: MascotImage(
                    assetPath: mascot,
                    semanticLabel: playing
                        ? '蓝猫为练习鼓掌'
                        : paused
                        ? '蓝猫陪伴休息'
                        : '蓝猫等待练习开始',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        playing
                            ? '保持节奏'
                            : paused
                            ? '练习已暂停'
                            : '准备开始',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        playing
                            ? '跟随亮起的音区'
                            : paused
                            ? '进度已保留'
                            : '播放后跟随提示演奏',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: '停止练习',
                  onPressed: controller.commandRunning
                      ? null
                      : controller.stopPlayback,
                  icon: const Icon(Icons.stop_rounded),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('playPauseButton'),
                    onPressed: controller.commandRunning
                        ? null
                        : controller.togglePlayback,
                    icon: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    label: Text(playing ? '暂停' : '播放'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: controller.commandRunning
                      ? null
                      : controller.cycleSpeed,
                  child: Text('${controller.speed}×'),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 104,
                height: 82,
                child: MascotImage(
                  assetPath: mascot,
                  semanticLabel: playing
                      ? '蓝猫为练习鼓掌'
                      : paused
                      ? '蓝猫陪伴休息'
                      : '蓝猫等待练习开始',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playing
                          ? '保持节奏'
                          : paused
                          ? '练习已暂停'
                          : '准备开始',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 5),
                    AppStatusPill(
                      icon: playing
                          ? Icons.graphic_eq_rounded
                          : paused
                          ? Icons.pause_circle_outline_rounded
                          : Icons.spa_outlined,
                      label: playing
                          ? '跟随亮起的音区'
                          : paused
                          ? '进度已保留'
                          : '等待开始',
                      active: playing,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              key: const Key('playPauseButton'),
              style: FilledButton.styleFrom(minimumSize: const Size(164, 58)),
              onPressed: controller.commandRunning
                  ? null
                  : controller.togglePlayback,
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 30,
              ),
              label: Text(playing ? '暂停' : '播放'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: controller.commandRunning
                      ? null
                      : controller.stopPlayback,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('停止'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: controller.commandRunning
                      ? null
                      : controller.cycleSpeed,
                  icon: const Icon(Icons.speed_rounded),
                  label: Text('${controller.speed}×'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 13),
          const Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: AppColors.jadeSoft),
              SizedBox(width: 8),
              Expanded(child: Text('点击鼓面可查看音区；播放控制会同步到当前设备。')),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpeedChip extends StatelessWidget {
  const _SpeedChip({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.speed_rounded, size: 18),
      label: Text('${controller.speed}×'),
      tooltip: '切换练习速度',
      onPressed: controller.commandRunning ? null : controller.cycleSpeed,
    );
  }
}
