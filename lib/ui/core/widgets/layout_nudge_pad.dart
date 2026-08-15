import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class LayoutNudgePad extends StatelessWidget {
  const LayoutNudgePad({
    super.key,
    required this.onUp,
    required this.onDown,
    required this.onLeft,
    required this.onRight,
    this.width = 176,
    this.height = 88,
    this.buttonSize = 40,
  });

  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final double width;
  final double height;
  final double buttonSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '鼓面位置微调摇杆',
      child: SizedBox(
        key: const Key('layoutNudgePadSurface'),
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                AppColors.jadeDark.withValues(alpha: .94),
                AppColors.jade.withValues(alpha: .9),
              ],
            ),
            border: Border(
              top: BorderSide(color: AppColors.gold.withValues(alpha: .64)),
              bottom: BorderSide(color: AppColors.gold.withValues(alpha: .42)),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: .785398,
                child: Container(
                  width: buttonSize * .42,
                  height: buttonSize * .42,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .72),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: .34),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0, -.92),
                child: _NudgeButton(
                  key: const Key('nudgeUpButton'),
                  icon: Icons.keyboard_arrow_up_rounded,
                  label: '向上微调',
                  onPressed: onUp,
                  size: buttonSize,
                ),
              ),
              Align(
                alignment: const Alignment(0, .92),
                child: _NudgeButton(
                  key: const Key('nudgeDownButton'),
                  icon: Icons.keyboard_arrow_down_rounded,
                  label: '向下微调',
                  onPressed: onDown,
                  size: buttonSize,
                ),
              ),
              Align(
                alignment: const Alignment(-.94, 0),
                child: _NudgeButton(
                  key: const Key('nudgeLeftButton'),
                  icon: Icons.keyboard_arrow_left_rounded,
                  label: '向左微调',
                  onPressed: onLeft,
                  size: buttonSize,
                ),
              ),
              Align(
                alignment: const Alignment(.94, 0),
                child: _NudgeButton(
                  key: const Key('nudgeRightButton'),
                  icon: Icons.keyboard_arrow_right_rounded,
                  label: '向右微调',
                  onPressed: onRight,
                  size: buttonSize,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NudgeButton extends StatefulWidget {
  const _NudgeButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.size,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final double size;

  @override
  State<_NudgeButton> createState() => _NudgeButtonState();
}

class _NudgeButtonState extends State<_NudgeButton> {
  Timer? _repeatTimer;
  bool _pressed = false;

  void _startRepeating(LongPressStartDetails details) {
    widget.onPressed();
    _repeatTimer?.cancel();
    _repeatTimer = Timer.periodic(
      const Duration(milliseconds: 80),
      (_) => widget.onPressed(),
    );
  }

  void _stopRepeating([Object? _]) {
    _repeatTimer?.cancel();
    _repeatTimer = null;
    if (mounted && _pressed) setState(() => _pressed = false);
  }

  @override
  void dispose() {
    _repeatTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: Tooltip(
        message: '${widget.label}；长按连续移动',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: _stopRepeating,
          onLongPressStart: _startRepeating,
          onLongPressEnd: _stopRepeating,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: _pressed ? AppColors.gold : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: _pressed
                    ? AppColors.white.withValues(alpha: .72)
                    : Colors.transparent,
              ),
            ),
            child: Icon(
              widget.icon,
              size: widget.size * .625,
              color: _pressed
                  ? AppColors.jadeDark
                  : AppColors.white.withValues(alpha: .9),
            ),
          ),
        ),
      ),
    );
  }
}
