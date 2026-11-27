import 'dart:ui';

import 'package:flutter/material.dart';

import '../app_theme.dart';

/// 首页底部的毛玻璃按钮（主/次两种样式）。
class SoftActionButton extends StatelessWidget {
  const SoftActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final foreground = primary ? Palette.ink : Colors.white;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Material(
            color: primary
                ? Palette.cream
                : Colors.white.withValues(alpha: 0.13),
            child: InkWell(
              onTap: onTap,
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: primary
                        ? Palette.cream
                        : Colors.white.withValues(alpha: 0.30),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 13, color: foreground),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: sansStyle(
                        size: 12,
                        weight: primary ? FontWeight.w600 : FontWeight.w400,
                        color: foreground,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
