// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';

// Project imports:
import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';

class AccountSettingsThemeCardWidget extends StatelessWidget {
  const AccountSettingsThemeCardWidget({super.key, required this.headingText});
  final String headingText;

  @override
  Widget build(BuildContext context) {
    final themeBloc = context.watch<ThemeBloc>();
    return SwitchListTile(
      value: !themeBloc.isDarkTheme,
      onChanged: (_) => themeBloc.add(const ThemeEvent()),
      title: Text(
        headingText,
        style: Theme.of(context).textTheme.displayMedium,
      ),
    );
  }
}
