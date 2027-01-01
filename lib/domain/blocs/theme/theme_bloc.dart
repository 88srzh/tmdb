import 'package:comics_db_app/resources/app_themes.dart';
import 'package:comics_db_app/ui/widgets/settings/theme_preferences.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show immutable, ThemeData;
import 'package:flutter_bloc/flutter_bloc.dart';

part 'theme_event.dart';

part 'theme_state.dart';

class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  final ThemePreferences _preferences;

  ThemeBloc({ThemePreferences? preferences})
      : _preferences = preferences ?? ThemePreferences(),
        super(ThemeState.initial()) {
    on<ThemeEvent>(_switchTheme);
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final isLightTheme = await _preferences.getTheme();
      if (!isClosed) add(ThemeEvent.restore(isLightTheme: isLightTheme));
    } catch (_) {
      // Keep the initial theme if preferences are unavailable.
    }
  }

  Future<void> _switchTheme(ThemeEvent event, Emitter<ThemeState> emit) async {
    final restore = event.isLightTheme;
    final isLightTheme = restore ?? (state.theme != AppThemes.appThemeData[AppTheme.lightTheme]);
    emit(state.copyWith(
      theme: isLightTheme
          ? AppThemes.appThemeData[AppTheme.lightTheme]!
          : AppThemes.appThemeData[AppTheme.darkTheme]!,
    ));
    if (restore == null) {
      try {
        await _preferences.setTheme(isLightTheme);
      } catch (_) {
        // Theme switching should still work if saving fails.
      }
    }
  }

  bool get isDarkTheme =>
      state.theme == AppThemes.appThemeData[AppTheme.darkTheme] ? true : false;
}
