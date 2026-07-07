import 'package:flutter/material.dart';

/// Spotoolfy Design System - Typography Tokens
class AppTypography {
  static const double headerLetterSpacing = 2.0;

  static TextStyle headerStyle(TextStyle base) => base.copyWith(
        letterSpacing: headerLetterSpacing,
        fontWeight: FontWeight.bold,
      );

  static TextTheme createTextTheme(TextTheme base) {
    return base.copyWith(
      // 数值型重点信息
      headlineMedium: base.headlineMedium?.copyWith(
        fontWeight: FontWeight.bold,
      ),
      // 空状态标题、中层级标题
      titleMedium: base.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      // 标签型文本
      labelMedium: base.labelMedium?.copyWith(
        letterSpacing: headerLetterSpacing,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
