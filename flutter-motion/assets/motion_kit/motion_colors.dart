import 'package:flutter/material.dart';

/// The handful of colours the motion kit needs, read from the app's own
/// theme so the kit looks native in any project.
///
/// If the app has its own colour tokens, change this one file (or add a
/// `ThemeExtension`) and every widget in the kit follows.
class MotionColors {
  const MotionColors({
    required this.background,
    required this.foreground,
    required this.muted,
    required this.mutedForeground,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.destructive,
  });

  final Color background;
  final Color foreground;
  final Color muted;
  final Color mutedForeground;
  final Color border;
  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color destructive;

  static MotionColors of(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final dark = s.brightness == Brightness.dark;
    return MotionColors(
      background: s.surface,
      foreground: s.onSurface,
      muted: s.surfaceContainerHighest,
      mutedForeground: s.onSurfaceVariant,
      border: s.outlineVariant,
      primary: s.primary,
      onPrimary: s.onPrimary,
      success: dark ? const Color(0xFF34D399) : const Color(0xFF047857),
      destructive: s.error,
    );
  }
}

extension MotionColorsX on BuildContext {
  /// `context.mc.primary` and friends.
  MotionColors get mc => MotionColors.of(this);
}
