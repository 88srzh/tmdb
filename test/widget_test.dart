import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/domain/entity/people_details.dart';
import 'package:comics_db_app/generated/l10n.dart';
import 'package:comics_db_app/ui/components/social_link_button_widget.dart';
import 'package:comics_db_app/ui/navigation/main_navigation.dart';
import 'package:comics_db_app/ui/widgets/people_details/components/people_details_cast_widget.dart';
import 'package:comics_db_app/ui/widgets/people_details/people_details_cubit.dart';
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
import 'package:shared_preferences/shared_preferences.dart';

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
    SharedPreferences.setMockInitialValues({});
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

  testWidgets('PeopleDetailsCastWidget opens TV credits in tvDetails and movie credits in movieDetails', (tester) async {
    final cubit = PeopleDetailsCubit(1);
    addTearDown(cubit.close);

    Map<String, dynamic> credit(int id, String title, String mediaType) => <String, dynamic>{
          'character': 'Role $id',
          'credit_id': 'c$id',
          'release_date': '',
          'vote_count': 1,
          'video': false,
          'adult': false,
          'vote_average': 7.0,
          'title': title,
          'genre_ids': <dynamic>[],
          'original_language': 'en',
          'original_title': title,
          'popularity': 1.0,
          'id': id,
          'backdrop_path': null,
          'overview': '',
          'poster_path': null,
          'media_type': mediaType,
        };

    await cubit.updateData(PeopleDetails.fromJson(<String, dynamic>{
      'birthday': null,
      'known_for_department': 'Acting',
      'deathday': null,
      'id': 1,
      'name': 'Jane Doe',
      'also_known_as': <dynamic>[],
      'gender': 1,
      'biography': '',
      'popularity': 1.0,
      'place_of_birth': null,
      'profile_path': null,
      'adult': false,
      'imdb_id': null,
      'homepage': null,
      'credits': <String, dynamic>{
        'cast': <dynamic>[
          credit(11, 'M', 'movie'),
          credit(22, 'TV', 'tv'),
        ],
        'crew': <dynamic>[],
      },
    }));

    final pushedRoutes = <RouteSettings>[];
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<PeopleDetailsCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          onGenerateRoute: (settings) {
            pushedRoutes.add(settings);
            return MaterialPageRoute(builder: (_) => const Scaffold());
          },
          home: const Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(0.5)),
              child: PeopleDetailsCastWidget(knownFor: 'Known For'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(cubit.data.charactersData.map((e) => e.mediaType), ['movie', 'tv']);
    final items = find.byType(InkWell);
    await tester.tap(items.at(1));
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.tap(items.at(0));
    await tester.pumpAndSettle();

    expect(pushedRoutes, hasLength(2));
    expect(pushedRoutes[0].name, MainNavigationRouteNames.tvDetails);
    expect(pushedRoutes[0].arguments, 22);
    expect(pushedRoutes[1].name, MainNavigationRouteNames.movieDetails);
    expect(pushedRoutes[1].arguments, 11);
  });
}
