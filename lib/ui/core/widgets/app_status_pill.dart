import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppStatusPill extends StatelessWidget {
  const AppStatusPill({
    super.key,
    required this.icon,
    required this.label,
    this.active = true,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? AppColors.jadeDark : AppColors.inkSoft;
    final background = active ? AppColors.jadeMist : AppColors.paperDeep;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: active ? AppColors.jadeSoft : AppColors.outline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
