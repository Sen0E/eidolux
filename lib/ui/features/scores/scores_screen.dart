import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/assets/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_page_header.dart';
import '../../core/widgets/app_status_pill.dart';
import '../../core/widgets/mascot_image.dart';
import '../../core/widgets/responsive_content.dart';

class ScoresScreen extends StatefulWidget {
  const ScoresScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ScoresScreen> createState() => _ScoresScreenState();
}

class _ScoresScreenState extends State<ScoresScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _duration(Duration value) =>
      '${value.inMinutes}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final scores = widget.controller.scores
        .where((score) => score.title.contains(_query))
        .toList();
    return ResponsiveContent(
      maxWidth: 820,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: '曲库',
            subtitle: '选择乐谱，开始一段专注练习',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppStatusPill(
                  icon: Icons.queue_music_rounded,
                  label: '${widget.controller.scores.length} 首',
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: '刷新曲库',
                  onPressed: widget.controller.refreshing
                      ? null
                      : () async {
                          await widget.controller.refresh();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.controller.connected
                                    ? '曲库已从设备刷新'
                                    : '界面预览模式下无需刷新',
                              ),
                            ),
                          );
                        },
                  icon: widget.controller.refreshing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _LibraryCompanion(controller: widget.controller),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: InputDecoration(
              hintText: '本机筛选乐谱标题',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '清空筛选',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '仅筛选当前设备已返回的列表',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: AnimatedSwitcher(
              key: const Key('scoreResultsMotion'),
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: .985, end: 1).animate(animation),
                  child: child,
                ),
              ),
              child: scores.isEmpty
                  ? SingleChildScrollView(
                      key: const Key('scoreResultsEmpty'),
                      child: AppCard(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                        child: Column(
                          children: [
                            const SizedBox(
                              width: 124,
                              height: 116,
                              child: MascotImage(
                                assetPath: AppAssets.catOnlyThinking,
                                semanticLabel: '蓝猫正在思考要找的乐谱',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '没有找到“$_query”',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            const Text('换个关键词试试，或清空筛选查看全部乐谱。'),
                          ],
                        ),
                      ),
                    )
                  : AppCard(
                      key: const Key('scoreResultsList'),
                      padding: EdgeInsets.zero,
                      child: ListView.separated(
                        key: const Key('scoreList'),
                        itemCount: scores.length,
                        separatorBuilder: (context, index) =>
                            const Divider(indent: 76, endIndent: 10, height: 1),
                        itemBuilder: (context, index) {
                          final score = scores[index];
                          return _ScoreTile(
                            sequence: index + 1,
                            score: score,
                            duration: _duration(score.duration),
                            selected:
                                score.id == widget.controller.selectedScore.id,
                            sourceLabel: widget.controller.previewMode
                                ? '界面示例乐谱'
                                : '设备乐谱',
                            onSelect: () => _showDetails(score),
                            onPlay: () => widget.controller.selectScore(
                              score,
                              play: true,
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDetails(ScoreSummary score) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.paperElevated,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                score.title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                '${_duration(score.duration)} · ${score.noteCount} 个音符 · ${widget.controller.previewMode ? '界面示例' : '设备乐谱'}',
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 64,
                child: CustomPaint(
                  painter: _TimelinePainter(noteCount: score.noteCount),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  widget.controller.selectScore(score, play: true);
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('选择并开始练习'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryCompanion extends StatelessWidget {
  const _LibraryCompanion({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.selectedScore;
    return Container(
      key: const Key('scoreCompanionStrip'),
      height: 88,
      decoration: BoxDecoration(
        color: AppColors.paperElevated.withValues(alpha: .62),
        border: const Border(
          top: BorderSide(color: AppColors.outline),
          bottom: BorderSide(color: AppColors.outline),
          right: BorderSide(color: AppColors.gold, width: 3),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 94,
            height: 86,
            child: MascotImage(
              assetPath: AppAssets.catOnlyExpecting,
              semanticLabel: '蓝猫期待一起选择乐谱',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '蓝猫的选曲角',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: AppColors.jadeDark),
                ),
                const SizedBox(height: 3),
                Text(
                  '已选《${selected.title}》 · ${controller.scores.length} 首可练习',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  controller.previewMode ? '当前来自界面示例曲库' : '曲库已与设备同步',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class _ScoreTile extends StatelessWidget {
  const _ScoreTile({
    required this.sequence,
    required this.score,
    required this.duration,
    required this.selected,
    required this.sourceLabel,
    required this.onSelect,
    required this.onPlay,
  });

  final int sequence;
  final ScoreSummary score;
  final String duration;
  final bool selected;
  final String sourceLabel;
  final VoidCallback onSelect;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected
            ? AppColors.jadeMist.withValues(alpha: .58)
            : Colors.transparent,
        border: Border(
          left: BorderSide(
            color: selected ? AppColors.jade : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _ScoreIdentity(
                  sequence: sequence,
                  noteCount: score.noteCount,
                  selected: selected,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              score.title,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.check_circle,
                              size: 17,
                              color: AppColors.jade,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$duration · ${score.noteCount} 个音符',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sourceLabel,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: '选择并播放${score.title}',
                  onPressed: onPlay,
                  icon: const Icon(Icons.play_arrow_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreIdentity extends StatelessWidget {
  const _ScoreIdentity({
    required this.sequence,
    required this.noteCount,
    required this.selected,
  });

  final int sequence;
  final int noteCount;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.jade : AppColors.inkSoft;
    return SizedBox(
      key: ValueKey('scoreIdentity-$sequence'),
      width: 54,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            sequence.toString().padLeft(2, '0'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 46,
            height: 13,
            child: CustomPaint(
              painter: _RhythmMarkPainter(
                seed: noteCount,
                color: color.withValues(alpha: .72),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RhythmMarkPainter extends CustomPainter {
  const _RhythmMarkPainter({required this.seed, required this.color});

  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final staffPaint = Paint()
      ..color = color.withValues(alpha: .24)
      ..strokeWidth = .7;
    for (var line = 0; line < 3; line++) {
      final y = size.height * (.25 + line * .25);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), staffPaint);
    }

    final notePaint = Paint()..color = color;
    for (var index = 0; index < 4; index++) {
      final x = size.width * (.12 + index * .25);
      final level = (seed + index * 3) % 3;
      final y = size.height * (.25 + level * .25);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 4.2, height: 3.2),
        notePaint,
      );
      canvas.drawLine(
        Offset(x + 1.8, y),
        Offset(x + 1.8, math.max(1, y - 5)),
        notePaint..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RhythmMarkPainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.color != color;
}

class _TimelinePainter extends CustomPainter {
  const _TimelinePainter({required this.noteCount});

  final int noteCount;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      line,
    );
    final marker = Paint()..color = AppColors.jade;
    final count = (noteCount / 10).round().clamp(6, 14);
    for (var i = 0; i < count; i++) {
      final x = size.width * (i + .5) / count;
      final height = 12.0 + (i % 3) * 7;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, size.height / 2),
            width: 4,
            height: height,
          ),
          const Radius.circular(2),
        ),
        marker,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter oldDelegate) =>
      oldDelegate.noteCount != noteCount;
}
