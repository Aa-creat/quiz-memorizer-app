import 'package:flutter/material.dart';

/// Spotoolfy Design System - Color Tokens
///
/// This system relies on Material 3 ColorScheme.
/// These tokens provide semantic mapping and specific color overrides.
class AppColors {
  // Brand Seed Color
  static const Color seedColor = Colors.indigo;

  // Semantic mappings helper (Can be used to tune the theme)
  static ColorScheme lightScheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: Brightness.light,
    // Soft low-saturation overrides if needed
    primaryContainer: const Color(0xFFE0E0FF),
    surfaceContainerLow: const Color(0xFFF7F7F7),
  );

  static ColorScheme darkScheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: Brightness.dark,
    surface: const Color(0xFF1A1C1E),
    surfaceContainerLow: const Color(0xFF2E3033),
  );

  // Utility to get colors with transparency as mentioned in design language
  static Color lowEmphasis(Color color) => color.withValues(alpha: 0.6);
}
