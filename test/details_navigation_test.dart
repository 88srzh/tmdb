import 'package:comics_db_app/domain/blocs/locale/locale_cubit.dart';
import 'package:comics_db_app/domain/entity/movie_details.dart';
import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/generated/l10n.dart';
import 'package:comics_db_app/ui/components/custom_appbar_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_details/components/movie_details_cast_and_crew_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_details/components/movie_details_full_cast_and_crew_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_details/components/movie_details_full_reviews_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_widget.dart';
import 'package:comics_db_app/ui/widgets/people_details/components/people_details_known_for_list_widget.dart';
import 'package:comics_db_app/ui/widgets/people_details/people_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/people_details/people_details_widget.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fixtures.dart';

class _FakeMovieDetailsCubit extends MovieDetailsCubit {
  final List<String> locales = [];

  _FakeMovieDetailsCubit(super.movieId);

  @override
  Future<void> setupMovieDetailsLocale(
      BuildContext context, String localeTag) async {
    if (state.localeTag == localeTag) return;
    locales.add(localeTag);
    emit(state.copyWith(localeTag: localeTag));
  }
}

class _FakeTvDetailsCubit extends TvDetailsCubit {
  final List<String> locales = [];

  _FakeTvDetailsCubit(super.tvId);

  @override
  Future<void> setupTvDetailsLocale(
      BuildContext context, String localeTag) async {
    if (state.localeTag == localeTag) return;
    locales.add(localeTag);
    emit(state.copyWith(localeTag: localeTag));
  }
}

class _FakePeopleDetailsCubit extends PeopleDetailsCubit {
  final List<String> locales = [];

  _FakePeopleDetailsCubit(super.peopleId);

  @override
  Future<void> setupPeopleDetailsLocale(
      BuildContext context, String localeTag) async {
    if (state.localeTag == localeTag) return;
    locales.add(localeTag);
    emit(state.copyWith(localeTag: localeTag));
  }
}

Future<void> _pumpPushedRoute(
  WidgetTester tester, {
  required List<BlocProvider> providers,
  required Widget child,
}) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
        BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        ...providers,
      ],
      child: Builder(
        builder: (context) {
          final locale = context.watch<LocaleCubit>().state;
          return MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            home: const Scaffold(body: Text('Home')),
          );
        },
      ),
    ),
  );

  final context = tester.element(find.text('Home'));
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => child));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets(
      'MovieDetailsWidget renders Scaffold with working back button immediately and on locale change',
      (tester) async {
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('RenderFlex overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);
    final cubit = _FakeMovieDetailsCubit(42);
    addTearDown(cubit.close);

    await _pumpPushedRoute(
      tester,
      providers: [BlocProvider<MovieDetailsCubit>.value(value: cubit)],
      child: const MovieDetailsWidget(),
    );

    expect(find.byType(MovieDetailsWidget), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(MovieDetailsWidget),
            matching: find.byType(Scaffold)),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(MovieDetailsWidget),
            matching: find.byType(CustomAppBar)),
        findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(cubit.locales, ['en']);

    await tester.tap(find.text('RU'));
    await tester.pump();

    expect(
        find.descendant(
            of: find.byType(MovieDetailsWidget),
            matching: find.byType(Scaffold)),
        findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(cubit.locales, ['en', 'ru']);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(MovieDetailsWidget), findsNothing);
  });

  testWidgets(
      'TvDetailsWidget renders Scaffold with working back button immediately',
      (tester) async {
    final cubit = _FakeTvDetailsCubit(55);
    addTearDown(cubit.close);

    await _pumpPushedRoute(
      tester,
      providers: [BlocProvider<TvDetailsCubit>.value(value: cubit)],
      child: const TvDetailsWidget(),
    );

    expect(
        find.descendant(
            of: find.byType(TvDetailsWidget), matching: find.byType(Scaffold)),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(TvDetailsWidget),
            matching: find.byType(CustomAppBar)),
        findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
      'PeopleDetailsWidget renders Scaffold with working back button immediately',
      (tester) async {
    final cubit = _FakePeopleDetailsCubit(7);
    addTearDown(cubit.close);

    await _pumpPushedRoute(
      tester,
      providers: [BlocProvider<PeopleDetailsCubit>.value(value: cubit)],
      child: const PeopleDetailsWidget(),
    );

    expect(
        find.descendant(
            of: find.byType(PeopleDetailsWidget),
            matching: find.byType(Scaffold)),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(PeopleDetailsWidget),
            matching: find.byType(CustomAppBar)),
        findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
      'MovieDetailsFullCastAndCrewWidget keeps Scaffold and back button with empty cast',
      (tester) async {
    final cubit = _FakeMovieDetailsCubit(42);
    addTearDown(cubit.close);

    await _pumpPushedRoute(
      tester,
      providers: [BlocProvider<MovieDetailsCubit>.value(value: cubit)],
      child: const MovieDetailsFullCastAndCrewWidget(),
    );

    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(CustomAppBar), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
      'MovieDetailsFullReviewsListWidget keeps Scaffold and back button with empty reviews',
      (tester) async {
    final cubit = _FakeMovieDetailsCubit(42);
    addTearDown(cubit.close);

    await _pumpPushedRoute(
      tester,
      providers: [BlocProvider<MovieDetailsCubit>.value(value: cubit)],
      child: const MovieDetailsFullReviewsListWidget(),
    );

    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(CustomAppBar), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
      'PeopleDetailsKnownForListWidget keeps Scaffold and back button with empty list',
      (tester) async {
    final cubit = _FakePeopleDetailsCubit(7);
    addTearDown(cubit.close);

    await _pumpPushedRoute(
      tester,
      providers: [BlocProvider<PeopleDetailsCubit>.value(value: cubit)],
      child: const PeopleDetailsKnownForListWidget(),
    );

    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(CustomAppBar), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
      'MovieDetailsCastWidget hides See All for empty cast and shows it when cast is present',
      (tester) async {
    final cubit = _FakeMovieDetailsCubit(42);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<MovieDetailsCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: const Scaffold(
              body: MovieDetailsCastWidget(topBilledCast: 'Top Billed Cast')),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('See All'), findsNothing);

    final json = buildMovieDetailsJson();
    json['credits'] = <String, dynamic>{
      'cast': <Map<String, dynamic>>[
        <String, dynamic>{
          'adult': false,
          'gender': 2,
          'id': 1,
          'known_for_department': 'Acting',
          'name': 'Actor',
          'original_name': 'Actor',
          'popularity': 1.0,
          'profile_path': null,
          'cast_id': 1,
          'character': 'Role',
          'credit_id': 'c1',
          'order': 0,
        },
      ],
      'crew': <dynamic>[],
    };
    cubit.updateData(MovieDetails.fromJson(json), false, false);
    await tester.pump();
    await tester.pump();
    expect(find.text('See All'), findsOneWidget);
  });
}
