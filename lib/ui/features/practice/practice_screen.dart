import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/assets/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_page_header.dart';
import '../../core/widgets/app_workspace_surface.dart';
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

    return LayoutBuilder(
      builder: (context, viewport) {
        final content = ResponsiveContent(
          maxWidth: 1040,
          bottomPadding: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                key: const Key('practicePageHeader'),
                title: controller.selectedScore.title,
                subtitle: '练习中 · 跟随鼓面亮起的音位演奏',
                trailing: Text(
                  '${(controller.progress * 100).round()}%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.jade,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 9),
              _PracticeTimeline(
                controller: controller,
                positionLabel: _time(position),
                durationLabel: _time(duration),
              ),
              const SizedBox(height: 8),
              Expanded(child: _PracticeWorkspace(controller: controller)),
            ],
          ),
        );

        final textScale = MediaQuery.textScalerOf(context).scale(1);
        if (viewport.maxHeight < 600 || textScale > 1.6) {
          return SingleChildScrollView(
            key: const PageStorageKey('practiceScroll'),
            child: SizedBox(
              height: math.max(textScale > 1.6 ? 960 : 720, viewport.maxHeight),
              child: content,
            ),
          );
        }
        return content;
      },
    );
  }
}

class _PracticeTimeline extends StatelessWidget {
  const _PracticeTimeline({
    required this.controller,
    required this.positionLabel,
    required this.durationLabel,
  });

  final AppController controller;
  final String positionLabel;
  final String durationLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            positionLabel,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Expanded(
          child: Slider(
            key: const Key('practiceProgress'),
            value: controller.progress,
            onChanged: controller.commandRunning
                ? null
                : controller.setProgress,
            onChangeEnd: controller.commandRunning ? null : controller.seekTo,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            durationLabel,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _PracticeWorkspace extends StatelessWidget {
  const _PracticeWorkspace({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final nextNote = controller.nextScheduledNote;
    LayoutPad? nextPad;
    if (nextNote != null) {
      for (final pad in controller.pads) {
        if (pad.noteKey == nextNote.noteKey) {
          nextPad = pad;
          break;
        }
      }
    }

    return AppWorkspaceSurface(
      key: const Key('practiceWorkspace'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 760;
          final stage = _PracticeStage(
            controller: controller,
            nextPad: nextPad,
            showMascot: !wide,
          );
          final transport = _PracticeTransport(
            controller: controller,
            compact: !wide,
            nextPad: nextPad,
          );

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: stage),
                const VerticalDivider(width: 1, color: AppColors.outline),
                SizedBox(width: 260, child: transport),
              ],
            );
          }
          return Column(
            children: [
              Expanded(child: stage),
              transport,
            ],
          );
        },
      ),
    );
  }
}

class _PracticeStage extends StatelessWidget {
  const _PracticeStage({
    required this.controller,
    required this.nextPad,
    required this.showMascot,
  });

  final AppController controller;
  final LayoutPad? nextPad;
  final bool showMascot;

  @override
  Widget build(BuildContext context) {
    final highlightedPadId = controller.practiceHighlightedPadId;
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = constraints.maxWidth < 430 ? 4.0 : 16.0;
        final info = Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: _StageLabel()),
              const SizedBox(width: 8),
              Expanded(child: _StageStats(controller: controller)),
            ],
          ),
        );
        final drum = LayoutBuilder(
          builder: (context, drumConstraints) {
            final availableHeight = math.max(0.0, drumConstraints.maxHeight);
            final drumWidth = math.min(
              constraints.maxWidth - inset * 2,
              availableHeight / .84,
            );
            return Align(
              alignment: const Alignment(0, -.08),
              child: SizedBox(
                width: math.max(0.0, drumWidth),
                height: math.max(0.0, drumWidth * .84),
                child: DrumLayoutCanvas(
                  pads: controller.pads,
                  selectedPadId: highlightedPadId,
                  onPadSelected: controller.selectPad,
                  viewMode: DrumViewMode.perspective,
                  lowPadScale: controller.lowPadScale,
                  midPadScale: controller.midPadScale,
                  highPadScale: controller.highPadScale,
                  centerPadScale: controller.centerPadScale,
                ),
              ),
            );
          },
        );

        if (!showMascot) {
          return Column(
            children: [
              info,
              Expanded(child: drum),
            ],
          );
        }
        return Column(
          children: [
            info,
            Expanded(child: drum),
            _CompanionCoach(controller: controller, nextPad: nextPad),
          ],
        );
      },
    );
  }
}

class _CompanionCoach extends StatelessWidget {
  const _CompanionCoach({required this.controller, required this.nextPad});

  final AppController controller;
  final LayoutPad? nextPad;

  @override
  Widget build(BuildContext context) {
    final playing = controller.playbackStatus == PlaybackStatus.playing;
    final paused = controller.playbackStatus == PlaybackStatus.paused;
    final title = playing
        ? '蓝猫正在陪你合奏'
        : paused
        ? '休息一下，进度还在'
        : '准备好就开始吧';
    final detail = playing
        ? '看准亮起的舌片，保持均匀节奏'
        : paused
        ? '继续播放后会从当前位置恢复'
        : controller.connected
        ? '播放与投影设备保持同步'
        : '当前为预览模式，可先熟悉音位';

    return Container(
      key: const Key('practiceCompanionPanel'),
      constraints: const BoxConstraints(minHeight: 136),
      padding: const EdgeInsets.fromLTRB(4, 0, 12, 4),
      child: Row(
        children: [
          SizedBox(
            key: const Key('practiceMascotSlot'),
            width: 174,
            height: 140,
            child: MascotImage(
              assetPath: _mascotFor(controller),
              semanticLabel: _mascotSemanticLabel(controller),
            ),
          ),
          Container(
            width: 2,
            height: 68,
            color: AppColors.gold.withValues(alpha: .62),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previousChildren, ?currentChild],
                  ),
                  child: Column(
                    key: ValueKey('$title:$detail'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: AppColors.jadeDark),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                _NextNoteInline(controller: controller, nextPad: nextPad),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StageLabel extends StatelessWidget {
  const _StageLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
      decoration: BoxDecoration(
        color: AppColors.paperElevated.withValues(alpha: .72),
        border: const Border(left: BorderSide(color: AppColors.gold, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '15 音空灵鼓',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              height: 1.2,
            ),
          ),
          Text(
            '中心音 1 · 环绕音 14',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontSize: 10, height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _StageStats extends StatelessWidget {
  const _StageStats({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final duration = controller.selectedScore.duration;
    final remaining = Duration(
      milliseconds: math.max(
        0,
        (duration.inMilliseconds * (1 - controller.progress)).round(),
      ),
    );
    final remainingLabel =
        '${remaining.inMinutes.toString().padLeft(2, '0')}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';
    return Container(
      key: const Key('practiceStageStats'),
      padding: const EdgeInsets.fromLTRB(10, 5, 8, 5),
      decoration: BoxDecoration(
        color: AppColors.paperElevated.withValues(alpha: .72),
        border: const Border(
          right: BorderSide(color: AppColors.jade, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${controller.selectedScore.noteCount} 音符 · ${controller.speed}×',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          Text(
            '剩余 $remainingLabel',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _NextNoteInline extends StatelessWidget {
  const _NextNoteInline({
    required this.controller,
    required this.nextPad,
    this.light = false,
  });

  final AppController controller;
  final LayoutPad? nextPad;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final title = nextPad == null ? '下一音' : '下一音 · ${nextPad!.label}';
    final detail = nextPad != null
        ? '${nextPad!.octaveLabel} 音区'
        : controller.connected
        ? '等待实时音符'
        : '预览模式';
    return Row(
      key: const Key('nextNoteCue'),
      children: [
        Icon(
          Icons.blur_circular_rounded,
          size: 17,
          color: light ? AppColors.gold : AppColors.jade,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 170),
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previousChildren, ?currentChild],
            ),
            child: Text(
              '$title · $detail',
              key: ValueKey('$title:$detail'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: light
                    ? AppColors.white.withValues(alpha: .84)
                    : AppColors.jadeDark,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PracticeTransport extends StatelessWidget {
  const _PracticeTransport({
    required this.controller,
    required this.compact,
    required this.nextPad,
  });

  final AppController controller;
  final bool compact;
  final LayoutPad? nextPad;

  @override
  Widget build(BuildContext context) {
    final playing = controller.playbackStatus == PlaybackStatus.playing;
    final paused = controller.playbackStatus == PlaybackStatus.paused;
    final title = playing
        ? '保持节奏'
        : paused
        ? '练习已暂停'
        : '准备开始';
    final subtitle = playing
        ? '跟随亮起音位'
        : paused
        ? '进度已保留'
        : '播放后跟随提示';

    if (compact) {
      return Container(
        key: const Key('practiceTransport'),
        padding: const EdgeInsets.fromLTRB(14, 7, 10, 7),
        decoration: BoxDecoration(
          color: AppColors.jadeDark.withValues(alpha: .92),
          border: Border(
            top: BorderSide(color: AppColors.gold.withValues(alpha: .58)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.white.withValues(alpha: .68),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: '停止练习',
              onPressed: controller.commandRunning
                  ? null
                  : controller.stopPlayback,
              color: AppColors.white,
              disabledColor: AppColors.white.withValues(alpha: .3),
              icon: const Icon(Icons.stop_rounded),
            ),
            const SizedBox(width: 3),
            _PlayButton(controller: controller, playing: playing),
            const SizedBox(width: 3),
            TextButton(
              onPressed: controller.commandRunning
                  ? null
                  : controller.cycleSpeed,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text('${controller.speed}×'),
            ),
          ],
        ),
      );
    }

    return Container(
      color: AppColors.jadeDark.withValues(alpha: .92),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        children: [
          SizedBox(
            width: 170,
            height: 132,
            child: MascotImage(
              assetPath: _mascotFor(controller),
              semanticLabel: _mascotSemanticLabel(controller),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: AppColors.white.withValues(alpha: .68)),
          ),
          const SizedBox(height: 14),
          _NextNoteInline(
            controller: controller,
            nextPad: nextPad,
            light: true,
          ),
          const Spacer(),
          _PlayButton(controller: controller, playing: playing, large: true),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: controller.commandRunning
                      ? null
                      : controller.stopPlayback,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.white,
                    side: BorderSide(
                      color: AppColors.white.withValues(alpha: .34),
                    ),
                  ),
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('停止'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: controller.commandRunning
                      ? null
                      : controller.cycleSpeed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.white,
                    side: BorderSide(
                      color: AppColors.white.withValues(alpha: .34),
                    ),
                  ),
                  child: Text('${controller.speed}×'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.controller,
    required this.playing,
    this.large = false,
  });

  final AppController controller;
  final bool playing;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 72.0 : 58.0;
    return SizedBox.square(
      dimension: size,
      child: IconButton.filled(
        key: const Key('playPauseButton'),
        tooltip: playing ? '暂停练习' : '开始练习',
        onPressed: controller.commandRunning ? null : controller.togglePlayback,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.paperElevated,
          foregroundColor: AppColors.jadeDark,
          disabledBackgroundColor: AppColors.paperDeep,
        ),
        iconSize: large ? 34 : 28,
        icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
      ),
    );
  }
}

String _mascotFor(AppController controller) {
  final playing = controller.playbackStatus == PlaybackStatus.playing;
  final paused = controller.playbackStatus == PlaybackStatus.paused;
  if (playing) {
    return controller.nextScheduledNote == null
        ? AppAssets.catOnlyHappy
        : AppAssets.catOnlyApplauding;
  }
  return paused ? AppAssets.catOnlySleeping : AppAssets.catOnlyExpecting;
}

String _mascotSemanticLabel(AppController controller) {
  return switch (controller.playbackStatus) {
    PlaybackStatus.playing => '蓝猫为练习鼓掌',
    PlaybackStatus.paused => '蓝猫陪伴休息',
    PlaybackStatus.stopped => '蓝猫等待练习开始',
  };
}
