import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings({
    required this.fontScale,
    required this.themeMode,
    required this.forgettingCurveAlgo,
    required this.dailyReviewLimit,
  });

  factory AppSettings.defaults() {
    return const AppSettings(
      fontScale: 1.0,
      themeMode: 'system',
      forgettingCurveAlgo: 'sm2',
      dailyReviewLimit: 100,
    );
  }

  factory AppSettings.fromMap(Map<String, Object?> map) {
    final defaults = AppSettings.defaults();
    return AppSettings(
      fontScale: (map['fontScale'] as num?)?.toDouble() ?? defaults.fontScale,
      themeMode: map['themeMode'] as String? ?? defaults.themeMode,
      forgettingCurveAlgo: map['forgettingCurveAlgo'] as String? ?? defaults.forgettingCurveAlgo,
      dailyReviewLimit: (map['dailyReviewLimit'] as num?)?.toInt() ?? defaults.dailyReviewLimit,
    );
  }

  final double fontScale;
  final String themeMode;
  final String forgettingCurveAlgo;
  final int dailyReviewLimit;

  Map<String, Object?> toMap() {
    return {
      'fontScale': fontScale,
      'themeMode': themeMode,
      'forgettingCurveAlgo': forgettingCurveAlgo,
      'dailyReviewLimit': dailyReviewLimit,
    };
  }

  AppSettings copyWith({
    double? fontScale,
    String? themeMode,
    String? forgettingCurveAlgo,
    int? dailyReviewLimit,
  }) {
    return AppSettings(
      fontScale: fontScale ?? this.fontScale,
      themeMode: themeMode ?? this.themeMode,
      forgettingCurveAlgo: forgettingCurveAlgo ?? this.forgettingCurveAlgo,
      dailyReviewLimit: dailyReviewLimit ?? this.dailyReviewLimit,
    );
  }

  ThemeMode get themeModeValue {
    return switch (themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
