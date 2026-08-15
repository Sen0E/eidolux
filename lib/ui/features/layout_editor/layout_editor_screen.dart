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
        _SelectedPadBar(controller: controller, selected: selected),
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
                        showNudgeControls: true,
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  Expanded(child: _MobileCanvas(controller: controller)),
                  const Divider(height: 1),
                  _EditTools(
                    controller: controller,
                    selected: selected,
                    showNudgeControls: false,
                  ),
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
  const _SelectedPadBar({required this.controller, required this.selected});

  final AppController controller;
  final LayoutPad selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(selected.colorValue),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: 1.5),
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
          const SizedBox(width: 9),
          Expanded(
            child: AnimatedSwitcher(
              key: const Key('selectedPadCoordinates'),
              duration: const Duration(milliseconds: 170),
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previousChildren, ?currentChild],
              ),
              child: Text(
                '${selected.label} ${selected.octaveLabel}  ·  X ${selected.x.toStringAsFixed(3)}  ·  Y ${selected.y.toStringAsFixed(3)}',
                key: ValueKey('selectedPadCoordinates:${selected.id}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.jade,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'rev ${controller.layoutRevision}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _MobileCanvas extends StatelessWidget {
  const _MobileCanvas({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final nudgeHeight = math.min(
          78.0,
          math.max(64.0, constraints.maxHeight * .16),
        );
        final nudgeWidth = math.min(176.0, constraints.maxWidth * .52);
        final buttonSize = math.min(38.0, nudgeHeight * .48);
        return Column(
          children: [
            Expanded(
              child: _DrumViewport(
                controller: controller,
                alignment: Alignment.bottomCenter,
              ),
            ),
            LayoutNudgePad(
              width: nudgeWidth,
              height: nudgeHeight,
              buttonSize: buttonSize,
              onUp: () => controller.nudgeSelectedPad(0, -.005),
              onDown: () => controller.nudgeSelectedPad(0, .005),
              onLeft: () => controller.nudgeSelectedPad(-.005, 0),
              onRight: () => controller.nudgeSelectedPad(.005, 0),
            ),
          ],
        );
      },
    );
  }
}

class _DrumViewport extends StatelessWidget {
  const _DrumViewport({
    required this.controller,
    this.alignment = Alignment.center,
  });

  final AppController controller;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dimension = math.min(constraints.maxWidth, constraints.maxHeight);
        return Align(
          alignment: alignment,
          child: SizedBox.square(
            dimension: dimension,
            child: DrumLayoutCanvas(
              pads: controller.pads,
              selectedPadId: controller.selectedPadId,
              editable: true,
              onPadSelected: controller.selectPad,
              onPadMoved: controller.movePad,
            ),
          ),
        );
      },
    );
  }
}

class _EditTools extends StatelessWidget {
  const _EditTools({
    required this.controller,
    required this.selected,
    required this.showNudgeControls,
  });

  final AppController controller;
  final LayoutPad selected;
  final bool showNudgeControls;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('layoutEditTools'),
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      child: Column(
        mainAxisSize: showNudgeControls ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PadSizeEditor(controller: controller, selected: selected),
          if (showNudgeControls) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text('位置微调', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final height = math.min(96.0, constraints.maxHeight);
                    final width = math.min(
                      190.0,
                      math.min(constraints.maxWidth, height * 2),
                    );
                    return LayoutNudgePad(
                      width: width,
                      height: height,
                      buttonSize: math.min(44, height * .46),
                      onUp: () => controller.nudgeSelectedPad(0, -.005),
                      onDown: () => controller.nudgeSelectedPad(0, .005),
                      onLeft: () => controller.nudgeSelectedPad(-.005, 0),
                      onRight: () => controller.nudgeSelectedPad(.005, 0),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 10),
          ] else
            const SizedBox(height: 8),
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
  const _PadSizeEditor({required this.controller, required this.selected});

  final AppController controller;
  final LayoutPad selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('音位尺寸', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(width: 4),
        Expanded(
          child: Slider(
            key: const Key('padRadiusSlider'),
            min: .001,
            max: .25,
            value: selected.radius,
            onChanged: controller.setSelectedPadRadius,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '${(selected.radius * 100).toStringAsFixed(1)}%',
            textAlign: TextAlign.end,
          ),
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
