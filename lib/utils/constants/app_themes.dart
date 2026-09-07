import 'package:flutter/material.dart';

class AppThemePalette {
  const AppThemePalette({
    required this.id,
    required this.name,
    required this.primary,
    required this.primaryDark,
    required this.primaryLite,
    required this.accentSoft,
  });

  final String id;
  final String name;
  final Color primary;
  final Color primaryDark;
  final Color primaryLite;
  final Color accentSoft;
}

class AppThemes {
  AppThemes._();

  static const green = AppThemePalette(
    id: 'green',
    name: 'Green',
    primary: Color(0xFF1B823E),
    primaryDark: Color(0xFF067028),
    primaryLite: Color(0xFF50AF4D),
    accentSoft: Color(0xFFFBF6E3),
  );

  static const blue = AppThemePalette(
    id: 'blue',
    name: 'Blue',
    primary: Color(0xFF1E5FA8),
    primaryDark: Color(0xFF0D447A),
    primaryLite: Color(0xFF4A8FD4),
    accentSoft: Color(0xFFE8F1FB),
  );

  static const teal = AppThemePalette(
    id: 'teal',
    name: 'Teal',
    primary: Color(0xFF0F766E),
    primaryDark: Color(0xFF115E59),
    primaryLite: Color(0xFF2AA89A),
    accentSoft: Color(0xFFE6F6F4),
  );

  static const List<AppThemePalette> all = [green, blue, teal];

  static AppThemePalette byId(String? id) {
    for (final theme in all) {
      if (theme.id == id) return theme;
    }
    return green;
  }
}
