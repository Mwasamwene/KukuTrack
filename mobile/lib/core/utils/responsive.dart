import 'package:flutter/material.dart';

/// Responsive sizing based on a 390dp design baseline (iPhone 14 Pro).
/// Scale factor is clamped to [0.82, 1.15] so small and large phones
/// stay within a comfortable range rather than stretching or shrinking too much.
extension Responsive on BuildContext {
  double get sw => MediaQuery.sizeOf(this).width;
  double get sh => MediaQuery.sizeOf(this).height;
  double get _sf => (sw / 390).clamp(0.82, 1.15);

  /// Scale a font size proportionally to screen width.
  double sp(double size) => size * _sf;

  /// Scale a dimension (padding, margin, widget size) proportionally.
  double r(double size) => size * _sf;

  /// Standard horizontal screen padding (~14dp on 390dp screen).
  double get hPad => r(14);

  /// Safe bottom padding that clears the bottom nav bar.
  double get bottomPad => r(56) + MediaQuery.paddingOf(this).bottom;
}
