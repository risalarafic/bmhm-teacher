import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/constants/app_themes.dart';
import '../utils/constants/colors.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider({String? themeId}) {
    _id = AppThemes.byId(themeId).id;
    AppColors.apply(palette);
  }

  static const prefsKey = 'app_theme';

  late String _id;

  String get id => _id;

  AppThemePalette get palette => AppThemes.byId(_id);

  Future<void> setTheme(String themeId) async {
    final next = AppThemes.byId(themeId);
    if (next.id == _id) return;
    _id = next.id;
    AppColors.apply(next);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, _id);
  }
}
