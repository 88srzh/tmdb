import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/domain/entity/tv_details.dart';
import 'package:comics_db_app/generated/l10n.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_seasons_widget.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'helpers/fixtures.dart';

Map<String, dynamic> _seasonJson({
  required int seasonNumber,
  required String name,
  required String airDate,
  required int episodeCount,
}) {
  return <String, dynamic>{
    'air_date': airDate,
    'episode_count': episodeCount,
    'id': 900 + seasonNumber,
    'name': name,
    'overview': '',
    'poster_path': null,
    'season_number': seasonNumber,
    'vote_average': 7.5,
  };
}

Map<String, dynamic> _tvDetailsJsonWithMixedSeasons() {
  final json = buildTvDetailsJson();
  json['seasons'] = <Map<String, dynamic>>[
    _seasonJson(seasonNumber: 1, name: 'Season 1', airDate: '2019-03-10', episodeCount: 10),
    _seasonJson(seasonNumber: 3, name: 'Season 3', airDate: '2022-06-15', episodeCount: 8),
    _seasonJson(seasonNumber: 0, name: 'Specials', airDate: '2010-01-01', episodeCount: 2),
  ];
  return json;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ru');
  });

  test('TvDetailsCubit uses latest regular season for season card dates and ignores Specials', () async {
    final cubit = TvDetailsCubit(55);
    addTearDown(cubit.close);
    final details = TVDetails.fromJson(_tvDetailsJsonWithMixedSeasons());

    cubit.updateData(details, false, false);

    expect(cubit.state.currentSeason?.name, 'Season 3');
    expect(cubit.state.currentSeason?.seasonNumber, 3);
    expect(cubit.state.currentSeason?.episodeCount, 8);
    expect(cubit.state.airDateOfSeason, '2022');
    expect(cubit.state.lastAirDate, DateFormat.yMMMMd().format(DateTime(2022, 6, 15)));
  });

  test('TvDetailsCubit picks highest season number even when list is unordered', () async {
    final cubit = TvDetailsCubit(55);
    addTearDown(cubit.close);
    final details = TVDetails.fromJson(_tvDetailsJsonWithMixedSeasons());
    final reordered = <Season>[details.seasons[1], details.seasons[0], details.seasons[2]];

    expect(cubit.makeCurrentSeason(reordered)?.seasonNumber, 3);
    expect(cubit.makeCurrentSeason(const []), isNull);
  });

  testWidgets('TvDetailsSeasonsWidget shows localized strings and consistent season data', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final cubit = TvDetailsCubit(55);
    addTearDown(cubit.close);
    cubit.updateData(TVDetails.fromJson(_tvDetailsJsonWithMixedSeasons()), false, false);

    final themeBloc = ThemeBloc();
    addTearDown(themeBloc.close);

    Future<void> pumpForLocale(Locale locale) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: BlocProvider<TvDetailsCubit>.value(
            value: cubit,
            child: BlocProvider<ThemeBloc>.value(
              value: themeBloc,
              child: const Scaffold(
                body: TvDetailsSeasonsWidget(currentSeason: 'Current'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpForLocale(const Locale('en'));
    expect(find.text('Season 3'), findsOneWidget);
    expect(find.text('2022 • 8 episodes'), findsOneWidget);
    expect(find.textContaining('Season 3 of "Test Show"'), findsOneWidget);
    expect(find.text('See all seasons'), findsOneWidget);
    expect(find.textContaining('Смотреть все сезоны'), findsNothing);

    await pumpForLocale(const Locale('ru'));
    expect(find.textContaining('Сезон 3 сериала "Test Show"'), findsOneWidget);
    expect(find.text('Смотреть все сезоны'), findsOneWidget);
    expect(find.text('Season 1'), findsNothing);
  });
}
