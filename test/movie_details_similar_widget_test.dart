import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/ui/navigation/main_navigation.dart';
import 'package:comics_db_app/ui/widgets/movie_details/components/movie_details_similar_data.dart';
import 'package:comics_db_app/ui/widgets/movie_details/components/movie_details_similar_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMovieDetailsCubit extends MovieDetailsCubit {
  _FakeMovieDetailsCubit(super.movieId);
}

void main() {
  Future<_FakeMovieDetailsCubit> pumpSimilarWidget(
    WidgetTester tester, {
    required int similarCount,
  }) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final cubit = _FakeMovieDetailsCubit(42);
    addTearDown(cubit.close);
    cubit.data.similarData = List<MovieDetailsSimilarData>.generate(
      similarCount,
      (i) => MovieDetailsSimilarData(
        id: 100 + i,
        title: 'Similar $i',
        genreIds: const <int>[],
      ),
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<MovieDetailsCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          onGenerateRoute: (settings) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => Scaffold(
                body: Text('Route: ${settings.name}'),
              ),
            );
          },
          home: const Scaffold(
            body: MovieDetailsSimilarWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    return cubit;
  }

  testWidgets('MovieDetailsSimilarWidget renders fewer than 9 similar movies without RangeError',
      (tester) async {
    await pumpSimilarWidget(tester, similarCount: 3);

    expect(tester.takeException(), isNull);
    expect(find.text('Similar 0'), findsOneWidget);
    expect(find.text('Similar 1'), findsOneWidget);
    expect(find.text('Similar 2'), findsOneWidget);
    expect(find.text('Similar 3'), findsNothing);
  });

  testWidgets('MovieDetailsSimilarWidget tap navigates to movieDetails with movie id',
      (tester) async {
    RouteSettings? pushed;
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final cubit = _FakeMovieDetailsCubit(42);
    addTearDown(cubit.close);
    cubit.data.similarData = const <MovieDetailsSimilarData>[
      MovieDetailsSimilarData(id: 100, title: 'Similar 0', genreIds: <int>[]),
      MovieDetailsSimilarData(id: 101, title: 'Similar 1', genreIds: <int>[]),
    ];

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<MovieDetailsCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          onGenerateRoute: (settings) {
            pushed = settings;
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const Scaffold(body: Text('Pushed')),
            );
          },
          home: const Scaffold(
            body: MovieDetailsSimilarWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Similar 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(pushed?.name, MainNavigationRouteNames.movieDetails);
    expect(pushed?.arguments, 101);
    expect(find.text('Pushed'), findsOneWidget);
  });
}
