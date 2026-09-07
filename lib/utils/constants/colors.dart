import 'package:flutter/material.dart';

import 'app_themes.dart';

class AppColors {
  AppColors._();

  static AppThemePalette _theme = AppThemes.green;

  static AppThemePalette get theme => _theme;

  static void apply(AppThemePalette theme) {
    _theme = theme;
  }

  static Color get primary => _theme.primary;
  static Color get primaryDark => _theme.primaryDark;
  static Color get primaryLite => _theme.primaryLite;
  static Color get loginGreen => _theme.primary;
  static Color get yellowSoft => _theme.accentSoft;

  static const Color yellow = Color(0xFFF5D76E);
  static const Color absentBg = Color(0xFFFFE4E6);
  static const Color red = Color(0xFFD64545);
  static const Color blue = Color(0xFF2E7DD2);
  static const Color green = Color(0xFF1B823E);
  static const Color bg = Color(0xFFF4F7FB);
  static const Color cardBg = Colors.white;
  static const Color fieldBg = Color(0xFFF7F8FA);
  static const Color border = Color(0xFFE6E6E6);
  static const Color textDark = Color(0xFF1A1A1A);
  static const Color textBody = Colors.black87;
  static const Color grey = Color(0xFF979797);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF292929);
}

Color get primaryColor => AppColors.primary;
const black = AppColors.black;
const grey = AppColors.grey;
const white = AppColors.white;
