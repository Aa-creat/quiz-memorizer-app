import 'package:flutter/animation.dart';

/// Spotoolfy Design System - Motion Tokens
class AppMotion {
  static const Duration short = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 400);
  static const Duration long = Duration(milliseconds: 1200);
  static const Duration extraLong = Duration(milliseconds: 2000);

  static const Curve defaultCurve = Curves.easeInOutCubic;
  static const Curve elasticCurve = Curves.elasticInOut;

  // Animation patterns
  static const double pulseScaleSmall = 0.95;
  static const double pulseScaleLarge = 1.05;
}
