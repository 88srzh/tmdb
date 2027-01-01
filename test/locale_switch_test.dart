import 'package:comics_db_app/domain/blocs/locale/locale_cubit.dart';
import 'package:comics_db_app/domain/blocs/movie/movie_popular_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/watchlist_movie_bloc.dart';
import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/generated/l10n.dart';
import 'package:comics_db_app/ui/components/custom_appbar_widget.dart';
import 'package:comics_db_app/ui/widgets/watchlist/movie/watchlist_movie_list_cubit.dart';
import 'package:comics_db_app/ui/widgets/watchlist/movie/watchlist_movie_list_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeWatchlistMovieCubit extends WatchlistMovieCubit {
  final List<String> locales = [];

  _FakeWatchlistMovieCubit({required super.watchlistBloc});

  @override
  void setupWatchlistLocale(String localeTag) {
    if (state.localeTag == localeTag) return;
    locales.add(localeTag);
    emit(state.copyWith(localeTag: localeTag));
  }
}

Widget _wrapApp(Widget home) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => ThemeBloc()),
      BlocProvider(create: (_) => LocaleCubit()),
    ],
    child: BlocBuilder<LocaleCubit, Locale>(
      builder: (context, locale) {
        return MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: home,
        );
      },
    ),
  );
}

void main() {
  test('LocaleCubit emits only on locale change', () async {
    final cubit = LocaleCubit();
    addTearDown(cubit.close);

    final emitted = <Locale>[];
    final sub = cubit.stream.listen(emitted.add);
    addTearDown(sub.cancel);

    cubit.setLocale(const Locale('ru'));
    cubit.setLocale(const Locale('ru'));
    cubit.setLocale(const Locale('en'));
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, const Locale('en'));
    expect(emitted, [const Locale('ru'), const Locale('en')]);
  });

  testWidgets('RU and EN buttons switch MaterialApp locale and S strings', (tester) async {
    await tester.pumpWidget(_wrapApp(
      Builder(
        builder: (context) => Scaffold(
          appBar: CustomAppBar(
            onTapRu: () => context.read<LocaleCubit>().setLocale(const Locale('ru')),
            onTapEn: () => context.read<LocaleCubit>().setLocale(const Locale('en')),
          ),
          body: Builder(
            builder: (context) => Text(S.of(context).watchlist),
          ),
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Watchlist'), findsOneWidget);

    await tester.tap(find.text('RU'));
    await tester.pumpAndSettle();

    final elementContext = tester.element(find.byType(Scaffold));
    expect(Localizations.localeOf(elementContext).languageCode, 'ru');
    expect(find.text('Список отслеживания'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(Localizations.localeOf(elementContext).languageCode, 'en');
    expect(find.text('Watchlist'), findsOneWidget);
  });

  testWidgets('WatchlistMovieWidget switches locale and reloads content locale on RU/EN tap', (tester) async {
    final bloc = WatchlistMovieBloc(const MovieListState.initial());
    final cubit = _FakeWatchlistMovieCubit(watchlistBloc: bloc);
    addTearDown(() async {
      await cubit.close();
      await bloc.close();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
          BlocProvider<WatchlistMovieCubit>.value(value: cubit),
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
              home: const WatchlistMovieWidget(),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(cubit.locales, ['en']);

    await tester.tap(find.text('RU'));
    await tester.pump();

    expect(Localizations.localeOf(tester.element(find.byType(WatchlistMovieWidget))).languageCode, 'ru');
    expect(cubit.locales, ['en', 'ru']);

    await tester.tap(find.text('EN'));
    await tester.pump();

    expect(cubit.locales, ['en', 'ru', 'en']);
  });
}
