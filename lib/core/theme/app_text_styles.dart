import 'package:flutter/material.dart';

abstract final class AppTextStyles {
  static const fontFamily = 'Roboto';
  static const heading = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );
  static const title = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  static const body = TextStyle(fontSize: 14, fontWeight: FontWeight.w400);
  static const bodyEmphasis = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w500);
  static const small = TextStyle(fontSize: 11, fontWeight: FontWeight.w500);
}
