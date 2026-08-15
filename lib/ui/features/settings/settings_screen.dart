import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_controller.dart';
import '../../core/assets/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_page_header.dart';
import '../../core/widgets/app_section_header.dart';
import '../../core/widgets/app_status_pill.dart';
import '../../core/widgets/mascot_image.dart';
import '../../core/widgets/responsive_content.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onManageConnection,
  });

  final AppController controller;
  final VoidCallback onManageConnection;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const PageStorageKey('settingsScroll'),
      child: ResponsiveContent(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: '设置',
              subtitle: '管理设备连接与投影视觉',
              trailing: AppStatusPill(
                icon: controller.settingsDirty
                    ? Icons.edit_outlined
                    : Icons.check_circle_outline_rounded,
                label: controller.settingsDirty ? '未保存' : '已同步',
                active: !controller.settingsDirty,
              ),
            ),
            const SizedBox(height: 12),
            _SettingsCompanion(controller: controller),
            const SizedBox(height: 18),
            if (controller.settingsConflict) ...[
              _SettingsConflictCard(controller: controller),
              const SizedBox(height: 18),
            ],
            AppSectionHeader(
              icon: Icons.hub_outlined,
              title: '设备连接',
              caption: controller.connected
                  ? '控制端与 DrumNext 服务状态'
                  : '连接设备后使用服务端权威数据',
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  _SettingRow(
                    icon: controller.connected
                        ? Icons.check_circle_outline
                        : Icons.cloud_off_outlined,
                    title: controller.connected ? '设备在线' : '尚未连接设备',
                    subtitle: controller.connected
                        ? controller.endpoint
                        : '当前正使用界面预览数据',
                    trailing: TextButton(
                      onPressed: onManageConnection,
                      child: Text(controller.connected ? '切换' : '去连接'),
                    ),
                  ),
                  const Divider(),
                  _SettingRow(
                    icon: Icons.info_outline,
                    title: '服务版本',
                    subtitle: controller.connected
                        ? controller.serviceVersion
                        : '连接成功后由 health 接口返回',
                  ),
                  if (controller.connected) ...[
                    const Divider(),
                    _SettingRow(
                      icon: controller.realtimeConnected
                          ? Icons.sync_rounded
                          : Icons.sync_problem_outlined,
                      title: '实时同步',
                      subtitle: controller.realtimeConnected
                          ? 'WebSocket 已连接，设备变化会自动同步'
                          : controller.realtimeReconnecting
                          ? '连接中断，正在自动重连'
                          : '实时通道暂未连接',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            const AppSectionHeader(
              icon: Icons.auto_awesome_outlined,
              title: '结束动画',
              caption: '选择乐谱播放结束时的投影表现',
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'calm',
                        icon: Icon(Icons.water_drop_outlined),
                        label: Text('清雅'),
                      ),
                      ButtonSegment(
                        value: 'spectacular',
                        icon: Icon(Icons.auto_awesome),
                        label: Text('绚丽'),
                      ),
                    ],
                    selected: {controller.endingAnimation},
                    onSelectionChanged: (value) =>
                        controller.setEndingAnimation(value.first),
                  ),
                  const SizedBox(height: 10),
                  _EndingAnimationPreview(mode: controller.endingAnimation),
                  const SizedBox(height: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      controller.endingAnimation == 'calm'
                          ? '清雅：以柔和水波收束画面，适合日常练习。'
                          : '绚丽：使用更鲜明的光效庆祝完整演奏。',
                      key: ValueKey(controller.endingAnimation),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const AppSectionHeader(
              icon: Icons.radar_rounded,
              title: '投影视觉',
              caption: '调整音符接近鼓面时的提示环效果',
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    secondary: const Icon(
                      Icons.monitor_heart_outlined,
                      color: AppColors.jade,
                    ),
                    title: const Text('显示性能信息'),
                    subtitle: const Text('在投影画面展示帧率等调试信息'),
                    value: controller.showPerformance,
                    onChanged: controller.setShowPerformance,
                  ),
                  const Divider(),
                  _SliderSetting(
                    sliderKey: const Key('ringOpacitySlider'),
                    title: '接近环透明度',
                    valueLabel: '${(controller.ringOpacity * 100).round()}%',
                    value: controller.ringOpacity,
                    min: .05,
                    max: 1,
                    onChanged: controller.setRingOpacity,
                  ),
                  const Divider(),
                  _SliderSetting(
                    sliderKey: const Key('ringWidthSlider'),
                    title: '接近环宽度',
                    valueLabel: '${controller.ringWidth.toStringAsFixed(1)} px',
                    value: controller.ringWidth,
                    min: 2,
                    max: 40,
                    onChanged: controller.setRingWidth,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const AppSectionHeader(
              icon: Icons.tune_rounded,
              title: '音区比例',
              caption: '分别调整低、中、高和中心鼓面的投影尺寸',
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _SliderSetting(
                    sliderKey: const Key('lowPadScaleSlider'),
                    title: '低音鼓面倍率',
                    valueLabel: '${controller.lowPadScale.toStringAsFixed(2)}×',
                    value: controller.lowPadScale,
                    min: .5,
                    max: 2,
                    onChanged: controller.setLowPadScale,
                  ),
                  const Divider(),
                  _SliderSetting(
                    sliderKey: const Key('midPadScaleSlider'),
                    title: '中音鼓面倍率',
                    valueLabel: '${controller.midPadScale.toStringAsFixed(2)}×',
                    value: controller.midPadScale,
                    min: .5,
                    max: 2,
                    onChanged: controller.setMidPadScale,
                  ),
                  const Divider(),
                  _SliderSetting(
                    sliderKey: const Key('highPadScaleSlider'),
                    title: '高音鼓面倍率',
                    valueLabel:
                        '${controller.highPadScale.toStringAsFixed(2)}×',
                    value: controller.highPadScale,
                    min: .5,
                    max: 2,
                    onChanged: controller.setHighPadScale,
                  ),
                  const Divider(),
                  _SliderSetting(
                    sliderKey: const Key('centerPadScaleSlider'),
                    title: '中心鼓面倍率',
                    valueLabel:
                        '${controller.centerPadScale.toStringAsFixed(2)}×',
                    value: controller.centerPadScale,
                    min: .5,
                    max: 2,
                    onChanged: controller.setCenterPadScale,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('saveSettingsButton'),
              onPressed:
                  !controller.settingsDirty ||
                      controller.settingsConflict ||
                      controller.commandRunning
                  ? null
                  : () async {
                      final saved = await controller.saveSettings();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            saved
                                ? controller.connected
                                      ? '投影设置已保存到设备'
                                      : '设置草稿已保存（预览模式）'
                                : '设置保存失败，本地草稿已保留',
                          ),
                        ),
                      );
                    },
              icon: const Icon(Icons.check_rounded),
              label: const Text('保存投影设置'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('discardSettingsButton'),
              onPressed: controller.settingsDirty && !controller.commandRunning
                  ? controller.discardSettingsChanges
                  : null,
              icon: const Icon(Icons.undo_rounded),
              label: const Text('放弃设置修改'),
            ),
            const SizedBox(height: 12),
            Text(
              '滑杆调整只更新本地草稿，点击保存后才会整体提交，避免连续发送请求。',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsCompanion extends StatelessWidget {
  const _SettingsCompanion({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final editing = controller.settingsDirty;
    return Container(
      key: const Key('settingsCompanionStrip'),
      constraints: const BoxConstraints(minHeight: 96),
      decoration: BoxDecoration(
        color: AppColors.paperElevated.withValues(alpha: .6),
        border: const Border(
          top: BorderSide(color: AppColors.outline),
          bottom: BorderSide(color: AppColors.outline),
          left: BorderSide(color: AppColors.gold, width: 3),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            height: 94,
            child: MascotImage(
              assetPath: editing
                  ? AppAssets.catOnlyThinking
                  : AppAssets.catOnlyExpecting,
              semanticLabel: editing ? '蓝猫正在核对投影设置' : '蓝猫等待调整投影设置',
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Column(
                key: ValueKey(editing),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    editing ? '蓝猫正在核对调整' : '投影视觉已经准备好',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.jadeDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    editing
                        ? '修改暂存在本地，确认效果后统一保存。'
                        : controller.connected
                        ? '当前参数已与设备同步。'
                        : '预览模式下也可以先试调各项参数。',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
      ),
    );
  }
}

class _EndingAnimationPreview extends StatelessWidget {
  const _EndingAnimationPreview({required this.mode});

  final String mode;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: TweenAnimationBuilder<double>(
        key: ValueKey('endingPreview:$mode'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          key: const Key('endingAnimationPreview'),
          painter: _EndingPreviewPainter(mode: mode, progress: progress),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _EndingPreviewPainter extends CustomPainter {
  const _EndingPreviewPainter({required this.mode, required this.progress});

  final String mode;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()..color = AppColors.jadeMist.withValues(alpha: .36),
    );
    final rule = Paint()
      ..color = AppColors.outline.withValues(alpha: .8)
      ..strokeWidth = 1;
    canvas
      ..drawLine(Offset.zero, Offset(size.width, 0), rule)
      ..drawLine(Offset(0, size.height), Offset(size.width, size.height), rule);

    final center = Offset(size.width / 2, size.height / 2);
    if (mode == 'calm') {
      final glow = Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.gold.withValues(alpha: .32 * progress),
            AppColors.jadeMist.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 34));
      canvas.drawCircle(center, 34, glow);
      for (var index = 0; index < 3; index++) {
        final radius = 9 + index * 10 + progress * 4;
        canvas.drawOval(
          Rect.fromCenter(
            center: center,
            width: radius * 2.5,
            height: radius * .72,
          ),
          Paint()
            ..color = AppColors.jade.withValues(
              alpha: (.5 - index * .11) * progress,
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
      canvas.drawCircle(
        center,
        4 + progress * 2,
        Paint()..color = AppColors.gold,
      );
      return;
    }

    final rayPaint = Paint()
      ..color = AppColors.gold.withValues(alpha: .72 * progress)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (var index = 0; index < 12; index++) {
      final angle = math.pi * 2 * index / 12;
      final inner = 10.0 + (index.isEven ? 3 : 0);
      final outer = inner + (17 + (index % 3) * 3) * progress;
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * inner,
        center + Offset(math.cos(angle), math.sin(angle)) * outer,
        rayPaint,
      );
    }
    canvas.drawCircle(
      center,
      9 * progress,
      Paint()..color = AppColors.jade.withValues(alpha: .88),
    );
    for (var index = 0; index < 6; index++) {
      final angle = math.pi * 2 * (index + .5) / 6;
      final point =
          center +
          Offset(math.cos(angle), math.sin(angle)) * (27 + index % 2 * 7);
      canvas.drawCircle(
        point,
        (index.isEven ? 2.6 : 1.8) * progress,
        Paint()..color = index.isEven ? AppColors.gold : AppColors.cinnabar,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EndingPreviewPainter oldDelegate) =>
      oldDelegate.mode != mode || oldDelegate.progress != progress;
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: AppColors.jadeSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _SliderSetting extends StatelessWidget {
  const _SliderSetting({
    this.sliderKey,
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final Key? sliderKey;
  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(title)),
              Text(
                valueLabel,
                style: const TextStyle(
                  color: AppColors.jade,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Slider(
            key: sliderKey,
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SettingsConflictCard extends StatelessWidget {
  const _SettingsConflictCard({required this.controller});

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
              Expanded(child: Text('设备设置已被其他客户端修改')),
            ],
          ),
          const SizedBox(height: 8),
          const Text('本地草稿仍然保留。请选择载入设备设置，或确认稍后用本地草稿覆盖。'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              TextButton(
                key: const Key('keepSettingsDraftButton'),
                onPressed: controller.keepSettingsDraft,
                child: const Text('保留并覆盖'),
              ),
              FilledButton.tonal(
                key: const Key('reloadRemoteSettingsButton'),
                onPressed: controller.reloadRemoteSettings,
                child: const Text('载入设备设置'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
