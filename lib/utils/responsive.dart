import 'package:flutter/material.dart';

/// Utility for responsive layout calculations
class Responsive {
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= 600 &&
      MediaQuery.of(context).size.width < 1200;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1200;

  static int getAdaptiveColumnCount(BuildContext context, {int base = 2}) {
    double width = MediaQuery.of(context).size.width;
    if (width < 600) return base;
    if (width < 900) return base + 1;
    if (width < 1200) return base + 2;
    return base + 3;
  }

  static double getChildAspectRatio(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    if (width > 600) return 1.1;
    return 2.2;
  }
}
