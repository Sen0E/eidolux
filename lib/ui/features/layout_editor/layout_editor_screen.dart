import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_page_header.dart';
import '../../core/widgets/app_status_pill.dart';
import '../../core/widgets/app_workspace_surface.dart';
import '../../core/widgets/drum_layout_canvas.dart';
import '../../core/widgets/layout_nudge_pad.dart';
import '../../core/widgets/responsive_content.dart';

class LayoutEditorScreen extends StatelessWidget {
  const LayoutEditorScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.pads.firstWhere(
      (pad) => pad.id == controller.selectedPadId,
    );
    return LayoutBuilder(
      builder: (context, viewport) {
        final content = ResponsiveContent(
          maxWidth: 980,
          bottomPadding: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: '15 音鼓面布局',
                trailing: AppStatusPill(
                  icon: controller.layoutDirty
                      ? Icons.edit_outlined
                      : Icons.cloud_done_outlined,
                  label: controller.layoutDirty
                      ? '未保存'
                      : 'rev ${controller.layoutRevision}',
                  active: !controller.layoutDirty,
                ),
              ),
              const SizedBox(height: 10),
              if (controller.layoutConflict) ...[
                _LayoutConflictCard(controller: controller),
                const SizedBox(height: 10),
              ],
              Expanded(
                child: AppWorkspaceSurface(
                  key: const Key('layoutWorkspace'),
                  child: _LayoutWorkspace(
                    controller: controller,
                    selected: selected,
                  ),
                ),
              ),
            ],
          ),
        );

        // 极矮窗口仍允许访问全部操作；常见手机尺寸使用无滚动的一屏布局。
        if (viewport.maxHeight < 500) {
          return SingleChildScrollView(
            key: const PageStorageKey('layoutScrollFallback'),
            child: SizedBox(height: 500, child: content),
          );
        }
        return content;
      },
    );
  }
}

class _LayoutWorkspace extends StatelessWidget {
  const _LayoutWorkspace({required this.controller, required this.selected});

  final AppController controller;
  final LayoutPad selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SelectedPadBar(selected: selected),
        const Divider(height: 1),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _DrumViewport(controller: controller)),
                    const VerticalDivider(width: 1),
                    SizedBox(
                      width: 310,
                      child: _EditTools(
                        controller: controller,
                        selected: selected,
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  Expanded(child: _DrumViewport(controller: controller)),
                  const Divider(height: 1),
                  _MobileEditDock(controller: controller, selected: selected),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SelectedPadBar extends StatelessWidget {
  const _SelectedPadBar({required this.selected});

  final LayoutPad selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
      color: AppColors.paperElevated.withValues(alpha: .44),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(selected.colorValue),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Color(selected.colorValue).withValues(alpha: .24),
                  blurRadius: 8,
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Text(
                selected.label,
                key: ValueKey(selected.id),
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '音位 ${selected.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.jadeDark,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                Text(
                  '${selected.octaveLabel} 音区',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          Row(
            key: const Key('selectedPadCoordinates'),
            mainAxisSize: MainAxisSize.min,
            children: [
              _CoordinateReadout(axis: 'X', value: selected.x),
              Container(
                width: 1,
                height: 30,
                margin: const EdgeInsets.symmetric(horizontal: 9),
                color: AppColors.outline,
              ),
              _CoordinateReadout(axis: 'Y', value: selected.y),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoordinateReadout extends StatelessWidget {
  const _CoordinateReadout({required this.axis, required this.value});

  final String axis;
  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 55,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            axis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.gold,
              fontWeight: FontWeight.w700,
              fontSize: 9,
              height: 1,
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Text(
              value.toStringAsFixed(3),
              key: ValueKey('$axis:$value'),
              style: const TextStyle(
                color: AppColors.jadeDark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileEditDock extends StatelessWidget {
  const _MobileEditDock({required this.controller, required this.selected});

  final AppController controller;
  final LayoutPad selected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final nudgeWidth = math.min(156.0, constraints.maxWidth * .46);
        return Container(
          key: const Key('layoutEditTools'),
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
          decoration: BoxDecoration(
            color: AppColors.paperElevated.withValues(alpha: .56),
            border: const Border(
              top: BorderSide(color: AppColors.gold, width: 2),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: nudgeWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              '位置微调',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: AppColors.jadeDark,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                            ),
                            const Spacer(),
                            Text(
                              '步进 .005',
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(fontSize: 9),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        LayoutNudgePad(
                          width: nudgeWidth,
                          height: 66,
                          buttonSize: 32,
                          onUp: () => controller.nudgeSelectedPad(0, -.005),
                          onDown: () => controller.nudgeSelectedPad(0, .005),
                          onLeft: () => controller.nudgeSelectedPad(-.005, 0),
                          onRight: () => controller.nudgeSelectedPad(.005, 0),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(width: 1, height: 70, color: AppColors.outline),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PadSizeEditor(
                      controller: controller,
                      selected: selected,
                      compact: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              _LayoutActions(controller: controller),
              if (controller.layoutValidationMessage case final message?) ...[
                const SizedBox(height: 5),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.cinnabar,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DrumViewport extends StatelessWidget {
  const _DrumViewport({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dimension = math.min(constraints.maxWidth, constraints.maxHeight);
        final drumDimension = math.max(0.0, dimension * .96);
        return SizedBox.expand(
          key: const Key('layoutCalibrationStage'),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const IgnorePointer(
                child: CustomPaint(painter: _CalibrationGuidePainter()),
              ),
              Center(
                child: SizedBox.square(
                  dimension: drumDimension,
                  child: DrumLayoutCanvas(
                    pads: controller.pads,
                    selectedPadId: controller.selectedPadId,
                    editable: true,
                    onPadSelected: controller.selectPad,
                    onPadMoved: controller.movePad,
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    color: AppColors.paperElevated.withValues(alpha: .72),
                    child: const Text(
                      'XY 校准',
                      style: TextStyle(
                        color: AppColors.jadeSoft,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CalibrationGuidePainter extends CustomPainter {
  const _CalibrationGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final center = size.center(Offset.zero);
    final guide = Paint()
      ..color = AppColors.jade.withValues(alpha: .1)
      ..strokeWidth = 1;
    final accent = Paint()
      ..color = AppColors.gold.withValues(alpha: .5)
      ..strokeWidth = 1.2;

    canvas
      ..drawLine(Offset(8, center.dy), Offset(size.width - 8, center.dy), guide)
      ..drawLine(
        Offset(center.dx, 8),
        Offset(center.dx, size.height - 8),
        guide,
      )
      ..drawCircle(center, 3, accent);

    for (var index = 1; index < 4; index++) {
      final fraction = index / 4;
      final x = size.width * fraction;
      final y = size.height * fraction;
      canvas
        ..drawLine(Offset(x, center.dy - 3), Offset(x, center.dy + 3), accent)
        ..drawLine(Offset(center.dx - 3, y), Offset(center.dx + 3, y), accent);
    }

    const inset = 8.0;
    const length = 18.0;
    final corners = <(Offset, double, double)>[
      (const Offset(inset, inset), 1, 1),
      (Offset(size.width - inset, inset), -1, 1),
      (Offset(inset, size.height - inset), 1, -1),
      (Offset(size.width - inset, size.height - inset), -1, -1),
    ];
    for (final corner in corners) {
      canvas
        ..drawLine(corner.$1, corner.$1 + Offset(length * corner.$2, 0), accent)
        ..drawLine(
          corner.$1,
          corner.$1 + Offset(0, length * corner.$3),
          accent,
        );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EditTools extends StatelessWidget {
  const _EditTools({required this.controller, required this.selected});

  final AppController controller;
  final LayoutPad selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('layoutEditTools'),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '精细调整',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: AppColors.jadeDark),
          ),
          const SizedBox(height: 2),
          Text('方向键每次移动 0.005', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final height = math.min(104.0, constraints.maxHeight);
                  final width = math.min(
                    208.0,
                    math.min(constraints.maxWidth, height * 2),
                  );
                  return LayoutNudgePad(
                    width: width,
                    height: height,
                    buttonSize: math.min(46, height * .44),
                    onUp: () => controller.nudgeSelectedPad(0, -.005),
                    onDown: () => controller.nudgeSelectedPad(0, .005),
                    onLeft: () => controller.nudgeSelectedPad(-.005, 0),
                    onRight: () => controller.nudgeSelectedPad(.005, 0),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _PadSizeEditor(controller: controller, selected: selected),
          const SizedBox(height: 12),
          _LayoutActions(controller: controller),
          if (controller.layoutValidationMessage case final message?) ...[
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: AppColors.cinnabar),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _PadSizeEditor extends StatelessWidget {
  const _PadSizeEditor({
    required this.controller,
    required this.selected,
    this.compact = false,
  });

  final AppController controller;
  final LayoutPad selected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final valueLabel = '${(selected.radius * 100).toStringAsFixed(1)}%';
    if (compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                '音位尺寸',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.jadeDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                valueLabel,
                style: const TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              key: const Key('padRadiusSlider'),
              min: .001,
              max: .25,
              value: selected.radius,
              onChanged: controller.setSelectedPadRadius,
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('音位尺寸', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            Text(
              valueLabel,
              style: const TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Slider(
          key: const Key('padRadiusSlider'),
          min: .001,
          max: .25,
          value: selected.radius,
          onChanged: controller.setSelectedPadRadius,
        ),
      ],
    );
  }
}

class _LayoutActions extends StatelessWidget {
  const _LayoutActions({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final compactStyle = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      ),
      visualDensity: VisualDensity.compact,
    );
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            key: const Key('saveLayoutButton'),
            style: compactStyle,
            onPressed:
                controller.layoutDirty &&
                    !controller.layoutConflict &&
                    controller.layoutValidationMessage == null &&
                    !controller.commandRunning
                ? () async {
                    final saved = await controller.saveLayout();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          saved
                              ? controller.connected
                                    ? '布局已保存到设备（revision ${controller.layoutRevision}）'
                                    : '布局草稿已保存（预览模式）'
                              : '布局保存失败，本地草稿已保留',
                        ),
                      ),
                    );
                  }
                : null,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('保存'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('discardLayoutButton'),
            style: compactStyle,
            onPressed: controller.layoutDirty && !controller.commandRunning
                ? () => _confirmDiscard(context)
                : null,
            icon: const Icon(Icons.undo_rounded, size: 18),
            label: const Text('放弃'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('resetLayoutButton'),
            style: compactStyle,
            onPressed: controller.commandRunning
                ? null
                : () => _confirmReset(context),
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: const Text('默认'),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDiscard(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('放弃布局修改？'),
        content: const Text('当前未保存的位置和尺寸调整将恢复为最近一次设备状态。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('继续编辑'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('放弃修改'),
          ),
        ],
      ),
    );
    if (confirmed == true) controller.discardLayoutChanges();
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('恢复默认布局？'),
        content: Text(
          controller.connected
              ? '当前未保存的调整会被清除，并立即请求设备恢复默认布局。'
              : '当前未保存的调整会被清除，并恢复为预览默认布局。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('恢复默认'),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.resetLayout();
  }
}

class _LayoutConflictCard extends StatelessWidget {
  const _LayoutConflictCard({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.paperElevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.sync_problem_outlined, color: AppColors.cinnabar),
              SizedBox(width: 10),
              Expanded(child: Text('设备布局已被其他客户端修改')),
            ],
          ),
          const SizedBox(height: 8),
          const Text('本地草稿仍然保留。请选择载入设备版本，或确认稍后用本地草稿覆盖。'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              TextButton(
                key: const Key('keepLayoutDraftButton'),
                onPressed: controller.keepLayoutDraft,
                child: const Text('保留并覆盖'),
              ),
              FilledButton.tonal(
                key: const Key('reloadRemoteLayoutButton'),
                onPressed: controller.reloadRemoteLayout,
                child: const Text('载入设备版本'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
