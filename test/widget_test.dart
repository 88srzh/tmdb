import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/generated/l10n.dart';
import 'package:comics_db_app/ui/components/social_link_button_widget.dart';
import 'package:comics_db_app/ui/navigation/main_navigation.dart';
import 'package:comics_db_app/ui/widgets/movie_details/components/movie_details_socials_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_network_data.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_other_information_widget.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_recommendations_data.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_recommendations_widget.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_season_details_list_widget.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_trailer_list_widget.dart';
import 'package:comics_db_app/ui/widgets/tv_details/components/tv_details_videos_data.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/tv_seasons/tv_season_cubit.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestTvDetailsCubit extends TvDetailsCubit {
  _TestTvDetailsCubit(super.tvId);

  void pushState(TvDetailsCubitState newState) => emit(newState);
}

class _TestMovieDetailsCubit extends MovieDetailsCubit {
  _TestMovieDetailsCubit(super.movieId);

  void pushState(MovieDetailsCubitState newState) => emit(newState);
}

Widget _wrap(ThemeBloc themeBloc, Widget child, {List<BlocProvider<dynamic>> providers = const []}) {
  return MultiBlocProvider(
    providers: [BlocProvider<ThemeBloc>.value(value: themeBloc), ...providers],
    child: MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  late ThemeBloc themeBloc;

  setUp(() {
    themeBloc = ThemeBloc();
  });

  tearDown(() async {
    await themeBloc.close();
  });

  testWidgets('TvDetailsTrailerListWidget renders nothing when there are no trailers', (tester) async {
    final cubit = _TestTvDetailsCubit(1);
    addTearDown(cubit.close);

    await tester.pumpWidget(_wrap(
      themeBloc,
      BlocProvider<TvDetailsCubit>.value(value: cubit, child: const TvDetailsTrailerListWidget()),
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Play Trailer'), findsNothing);

    cubit.pushState(cubit.state.copyWith(videosData: const [TvDetailsVideosData(key: 'abc123')]));
    await tester.pumpWidget(_wrap(
      themeBloc,
      BlocProvider<TvDetailsCubit>.value(value: cubit, child: const TvDetailsTrailerListWidget(key: ValueKey('withTrailer'))),
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Play Trailer'), findsOneWidget);
  });

  testWidgets('TvDetailsRecommendationsWidget uses actual list length instead of hardcoded 5', (tester) async {
    final cubit = _TestTvDetailsCubit(1);
    addTearDown(cubit.close);
    cubit.data.recommendationsData = List.generate(
      3,
      (i) => TvDetailsRecommendationsData(id: i + 1, name: 'Rec $i'),
    );

    await tester.pumpWidget(_wrap(
      themeBloc,
      BlocProvider<TvDetailsCubit>.value(
        value: cubit,
        child: const SingleChildScrollView(child: TvDetailsRecommendationsWidget(recommendations: 'Recommendations')),
      ),
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    final listView = tester.widget<ListView>(find.byType(ListView));
    final delegate = listView.childrenDelegate as SliverChildBuilderDelegate;
    expect(delegate.childCount, 3);
  });

  testWidgets('TvDetailsOtherInformationWidget handles null network logoPath without crashing', (tester) async {
    final cubit = _TestTvDetailsCubit(1);
    addTearDown(cubit.close);
    cubit.pushState(cubit.state.copyWith(
      networks: [TvDetailsNetworkData(name: 'Net', id: 1, logoPath: null, originCountry: '')],
    ));

    await tester.pumpWidget(_wrap(
      themeBloc,
      BlocProvider<TvDetailsCubit>.value(value: cubit, child: const TvDetailsOtherInformationWidget(statusText: 'Status')),
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(CachedNetworkImage), findsNothing);
  });

  testWidgets('MovieDetailsSocialsWidget hides empty social links and shows real ones', (tester) async {
    final cubit = _TestMovieDetailsCubit(1);
    addTearDown(cubit.close);

    await tester.pumpWidget(_wrap(
      themeBloc,
      BlocProvider<MovieDetailsCubit>.value(value: cubit, child: const MovieDetailsSocialsWidget()),
    ));
    await tester.pump();
    expect(find.byType(SocialLinkButton), findsNothing);

    cubit.pushState(cubit.state.copyWith(twitterId: 'tmdb', instagramId: ''));
    await tester.pumpWidget(_wrap(
      themeBloc,
      BlocProvider<MovieDetailsCubit>.value(
        value: cubit,
        child: const MovieDetailsSocialsWidget(key: ValueKey('withTwitter')),
      ),
    ));
    await tester.pump();

    expect(find.byType(SocialLinkButton), findsOneWidget);
  });

  testWidgets('MainNavigation passes tvId and seasonNumber to the episode screen factory', (tester) async {
    final themeBloc = ThemeBloc();
    addTearDown(themeBloc.close);
    await tester.pumpWidget(_wrap(themeBloc, const SizedBox()));
    final context = tester.element(find.byType(MaterialApp));

    final nav = MainNavigation();
    final route = nav.onGenerateRoute(const RouteSettings(
      name: MainNavigationRouteNames.tvDetailsListOfEpisodes,
      arguments: [77, 4],
    )) as MaterialPageRoute<dynamic>;

    final provider = route.builder(context);
    expect(provider, isA<BlocProvider<TvSeasonCubit>>());
    final child = (provider as BlocProvider<TvSeasonCubit>).child;
    expect(child, isA<TvDetailsSeasonDetailsListWidget>());
    final screen = child! as TvDetailsSeasonDetailsListWidget;
    expect(screen.tvId, 77);
    expect(screen.seasonNumber, 4);
  });
}
