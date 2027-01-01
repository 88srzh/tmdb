import 'package:comics_db_app/domain/blocs/movie/movie_popular_list_bloc.dart' show MovieListState;
import 'package:comics_db_app/domain/blocs/movie/watchlist_movie_bloc.dart';
import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_popular_list_bloc.dart' show TvListState;
import 'package:comics_db_app/domain/blocs/tv/watchlist_tv_list_bloc.dart';
import 'package:comics_db_app/ui/navigation/main_navigation.dart';
import 'package:comics_db_app/ui/widgets/movie_list/components/movie_list_data.dart';
import 'package:comics_db_app/ui/widgets/movie_list/movie_list_cubit_state.dart';
import 'package:comics_db_app/ui/widgets/tv_list/components/tv_list_data.dart';
import 'package:comics_db_app/ui/widgets/tv_list/tv_list_cubit_state.dart';
import 'package:comics_db_app/ui/widgets/watchlist/movie/watchlist_movie_list_cubit.dart';
import 'package:comics_db_app/ui/widgets/watchlist/movie/watchlist_movie_list_widget.dart' as movie_wl;
import 'package:comics_db_app/ui/widgets/watchlist/tv/watchlist_tv_list_cubit.dart';
import 'package:comics_db_app/ui/widgets/watchlist/tv/watchlist_tv_list_widget.dart' as tv_wl;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeWatchlistMovieCubit extends WatchlistMovieCubit {
  _FakeWatchlistMovieCubit() : super(watchlistBloc: WatchlistMovieBloc(const MovieListState.initial()));

  String? refreshedLocaleTag;

  void emitMovies() {
    emit(MovieListCubitState(
      movies: [
        MovieListData(
          id: 42,
          title: 'Test movie',
          posterPath: null,
          backdropPath: null,
          originalTitle: 'Test movie',
          overview: '',
          releaseDate: '',
        ),
      ],
      localeTag: 'en',
      totalResults: 1,
    ));
  }

  @override
  void setupWatchlistLocale(String localeTag) {}

  @override
  void showedWatchlistMovieAtIndex(int index) {}

  @override
  void updatedWatchlistMovies(String localeTag) {
    refreshedLocaleTag = localeTag;
  }

  @override
  Future<void> close() async {
    await super.close();
    await watchlistBloc.close();
  }
}

class _FakeWatchlistTVCubit extends WatchlistTVCubit {
  _FakeWatchlistTVCubit() : super(watchlistBloc: WatchlistTVBloc(const TvListState.initial()));

  int refreshCount = 0;

  void emitTvs() {
    emit(const TvListCubitState(
      tvs: [
        TvListData(
          id: 77,
          name: 'Test TV show',
          posterPath: null,
          backdropPath: null,
          overview: '',
          firstAirDate: '',
        ),
      ],
      localeTag: 'en',
      totalResults: 1,
    ));
  }

  @override
  void setupWatchlistLocale(String localeTag) {}

  @override
  void showedWatchlistTVAtIndex(int index) {}

  @override
  void showedWatchlistTvs() {
    refreshCount++;
  }

  @override
  Future<void> close() async {
    await super.close();
    await watchlistBloc.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ThemeBloc themeBloc;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    themeBloc = ThemeBloc();
  });

  tearDown(() async {
    await themeBloc.close();
  });

  testWidgets('Watchlist movie item tap opens movie details and refreshes on return', (tester) async {
    final cubit = _FakeWatchlistMovieCubit();
    addTearDown(cubit.close);
    final pushedRoutes = <RouteSettings>[];

    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    cubit.emitMovies();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        home: BlocProvider<ThemeBloc>.value(
          value: themeBloc,
          child: Scaffold(body: movie_wl.WatchlistPageWidget(cubit: cubit)),
        ),
        onGenerateRoute: (settings) {
          pushedRoutes.add(settings);
          return MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Movie details')));
        },
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(pushedRoutes, hasLength(1));
    expect(pushedRoutes.single.name, MainNavigationRouteNames.movieDetails);
    expect(pushedRoutes.single.arguments, 42);
    expect(cubit.refreshedLocaleTag, isNull);

    Navigator.of(tester.element(find.text('Movie details'))).pop();
    await tester.pumpAndSettle();

    expect(cubit.refreshedLocaleTag, 'en');
  });

  testWidgets('Watchlist TV item tap opens TV details and refreshes on return', (tester) async {
    final cubit = _FakeWatchlistTVCubit();
    addTearDown(cubit.close);
    final pushedRoutes = <RouteSettings>[];

    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    cubit.emitTvs();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        home: BlocProvider<ThemeBloc>.value(
          value: themeBloc,
          child: Scaffold(body: tv_wl.WatchlistPageWidget(cubit: cubit)),
        ),
        onGenerateRoute: (settings) {
          pushedRoutes.add(settings);
          return MaterialPageRoute(builder: (_) => const Scaffold(body: Text('TV details')));
        },
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(pushedRoutes, hasLength(1));
    expect(pushedRoutes.single.name, MainNavigationRouteNames.tvDetails);
    expect(pushedRoutes.single.arguments, 77);
    expect(cubit.refreshCount, 0);

    Navigator.of(tester.element(find.text('TV details'))).pop();
    await tester.pumpAndSettle();

    expect(cubit.refreshCount, 1);
  });

  testWidgets('WatchlistTVWidget shows refresh button that reloads TV list', (tester) async {
    final cubit = _FakeWatchlistTVCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ThemeBloc>.value(value: themeBloc),
            BlocProvider<WatchlistTVCubit>.value(value: cubit),
          ],
          child: const tv_wl.WatchlistTVWidget(),
        ),
      ),
    );
    await tester.pump();

    final fab = find.byType(FloatingActionButton);
    expect(fab, findsOneWidget);

    await tester.tap(fab);
    await tester.pump();

    expect(cubit.refreshCount, 1);
  });
}
