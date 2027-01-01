import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/resources/app_themes.dart';
import 'package:comics_db_app/ui/widgets/account/components/account_settings_theme_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ThemeBloc restores light theme from preferences', () async {
    SharedPreferences.setMockInitialValues({'theme_key': true});
    final bloc = ThemeBloc();
    addTearDown(bloc.close);

    await bloc.stream
        .firstWhere((s) => s.theme == AppThemes.appThemeData[AppTheme.lightTheme])
        .timeout(const Duration(seconds: 1));

    expect(bloc.state.theme, AppThemes.appThemeData[AppTheme.lightTheme]);
    expect(bloc.isDarkTheme, isFalse);
  });

  test('ThemeBloc defaults to dark theme and persists toggles', () async {
    SharedPreferences.setMockInitialValues({});
    final bloc = ThemeBloc();
    addTearDown(bloc.close);

    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.theme, AppThemes.appThemeData[AppTheme.darkTheme]);

    bloc.add(const ThemeEvent());
    await bloc.stream.firstWhere((s) => s.theme == AppThemes.appThemeData[AppTheme.lightTheme]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('theme_key'), isTrue);

    bloc.add(const ThemeEvent());
    await bloc.stream.firstWhere((s) => s.theme == AppThemes.appThemeData[AppTheme.darkTheme]);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(prefs.getBool('theme_key'), isFalse);
  });

  testWidgets('AccountSettingsThemeCardWidget switch reflects bloc state and survives rebuild', (tester) async {
    SharedPreferences.setMockInitialValues({'theme_key': true});
    final bloc = ThemeBloc();
    addTearDown(bloc.close);

    Widget buildApp(ThemeBloc bloc) {
      return MaterialApp(
        home: BlocProvider<ThemeBloc>.value(
          value: bloc,
          child: const Scaffold(
            body: AccountSettingsThemeCardWidget(headingText: 'Light theme'),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildApp(bloc));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);
    expect(bloc.isDarkTheme, isTrue);

    await tester.pumpWidget(buildApp(bloc));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
  });
}
