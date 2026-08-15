import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A continuous, translucent work area for immersive or editing screens.
///
/// Unlike [Card], this surface deliberately has no rounded outline. It uses
/// only horizontal rules so the scene background remains visually connected.
class AppWorkspaceSurface extends StatelessWidget {
  const AppWorkspaceSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.paperElevated.withValues(alpha: .38),
        border: const Border(
          top: BorderSide(color: AppColors.outline),
          bottom: BorderSide(color: AppColors.outline),
        ),
      ),
      child: child,
    );
  }
}
