import 'dart:async';

import 'package:comics_db_app/domain/api_client/movie_and_tv_api_client.dart';
import 'package:comics_db_app/domain/blocs/movie/movie_popular_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/now_playing_movie_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/top_rated_movie_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/upcoming_movie_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/people/popular_people_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_airing_today_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_on_the_air_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_popular_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_season_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_top_rated_list_bloc.dart';
import 'package:comics_db_app/domain/entity/movie.dart';
import 'package:comics_db_app/domain/entity/movie_response.dart';
import 'package:comics_db_app/domain/entity/people.dart';
import 'package:comics_db_app/domain/entity/people_response.dart';
import 'package:comics_db_app/domain/entity/trending_all.dart';
import 'package:comics_db_app/domain/entity/trending_all_response.dart';
import 'package:comics_db_app/domain/entity/tv.dart';
import 'package:comics_db_app/domain/entity/tv_response.dart';
import 'package:comics_db_app/domain/entity/tv_season_details.dart';
import 'package:comics_db_app/domain/entity/tv_season_response.dart';
import 'package:comics_db_app/ui/widgets/trending/trending_list_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Movie _movie(int id) => Movie(
      posterPath: null,
      adult: false,
      overview: '',
      genreIds: const [],
      id: id,
      originalTitle: 'Movie $id',
      originalLanguage: 'en',
      title: 'Movie $id',
      popularity: 1,
      voteCount: 1,
      video: false,
      voteAverage: 5,
    );

TV _tv(int id) => TV(
      posterPath: null,
      popularity: 1,
      id: id,
      backdropPath: null,
      voteAverage: 5,
      overview: '',
      firstAirDate: null,
      originCountry: const [],
      genreIds: const [],
      originalLanguage: 'en',
      voteCount: 1,
      name: 'TV $id',
      originalName: 'TV $id',
    );

People _person(int id) => People(profilePath: null, adult: false, id: id, name: 'Person $id', popularity: 1);

TrendingAll _trending(int id) => TrendingAll(
      posterPath: null,
      adult: false,
      overview: '',
      genreIds: const [],
      id: id,
      originalTitle: 'Trending $id',
      originalName: null,
      originalLanguage: 'en',
      title: 'Trending $id',
      popularity: 1,
      voteCount: 1,
      video: null,
      voteAverage: 5,
      mediaType: 'movie',
      name: null,
    );

TvSeasonDetails _episode(int id) => TvSeasonDetails(
      airDate: null,
      episodeNumber: id,
      episodeType: 'standard',
      id: id,
      name: 'Episode $id',
      overview: '',
      productionCode: '',
      runtime: 40,
      seasonNumber: 2,
      showId: 55,
      stillPath: null,
      voteAverage: 7,
      voteCount: 3,
      crew: const [],
      guestStars: const [],
    );

class FakeApiClient extends MovieAndTvApiClient {
  final List<int> searchMoviePages = [];
  final List<int> searchTvPages = [];
  final List<int> searchPeoplePages = [];
  final List<int> trendingAllPages = [];
  final List<int> seasonNumbers = [];
  final List<int> onTheAirPages = [];

  MovieResponse _movieResponse(int page, {required bool search}) {
    final base = page * 1000 + (search ? 0 : 500);
    return MovieResponse(
      page: page,
      movies: [_movie(base + 1), _movie(base + 2)],
      totalResults: 20,
      totalPages: 3,
    );
  }

  TVResponse _tvResponse(int page, {required bool search}) {
    final base = page * 1000 + (search ? 0 : 500);
    return TVResponse(
      page: page,
      tvs: [_tv(base + 1), _tv(base + 2)],
      totalResults: 20,
      totalPages: 3,
    );
  }

  @override
  Future<MovieResponse> searchMovie(int page, String locale, String query, String apiKey) async {
    searchMoviePages.add(page);
    return _movieResponse(page, search: true);
  }

  @override
  Future<TVResponse> searchTV(int page, String locale, String query, String apiKey) async {
    searchTvPages.add(page);
    return _tvResponse(page, search: true);
  }

  @override
  Future<MovieResponse> discoverPopularMovie(int page, String locale, String apiKey, bool includeAdult,
          bool includeVideo, String sortBy) async =>
      _movieResponse(page, search: false);

  @override
  Future<MovieResponse> discoverNowPlayingMovie(int page, String locale, String apiKey, bool includeAdult,
          bool includeVideo, String sortBy, int withReleaseType, String releaseDateGte, String releaseDateLte) async =>
      _movieResponse(page, search: false);

  @override
  Future<MovieResponse> upcomingMovie(int page, String locale, String apiKey) async =>
      _movieResponse(page, search: false);

  @override
  Future<MovieResponse> discoverTopRatedMovie(int page, String locale, String apiKey, bool includeAdult,
          bool includeVideo, String sortBy, String withoutGenres, double voteCountGte) async =>
      _movieResponse(page, search: false);

  @override
  Future<TVResponse> discoverPopularTV(int page, String locale, String apiKey, bool includeAdult,
          bool includeNullFirstAirDates, String sortBy) async =>
      _tvResponse(page, search: false);

  @override
  Future<TVResponse> discoverTopRatedTV(int page, String locale, String apiKey, bool includeAdult,
          bool includeNullFirstAirDates, String sortBy, double? voteCountGte) async =>
      _tvResponse(page, search: false);

  @override
  Future<TVResponse> discoverAiringTodayTV(int page, String locale, String apiKey) async =>
      _tvResponse(page, search: false);

  @override
  Future<TVResponse> onTheAirTV(int page, String locale, String apiKey) async {
    onTheAirPages.add(page);
    return _tvResponse(page, search: false);
  }

  @override
  Future<PeopleResponse> popularPeople(int page, String locale, String apiKey) async {
    return PeopleResponse(
      page: page,
      people: [_person(page * 1000), _person(page * 1000 + 1)],
      totalResults: 10,
      totalPages: 3,
    );
  }

  @override
  Future<PeopleResponse> searchPeople(int page, String locale, String query, String apiKey) async {
    searchPeoplePages.add(page);
    return PeopleResponse(
      page: page,
      people: [_person(page * 10000), _person(page * 10000 + 1)],
      totalResults: 10,
      totalPages: 3,
    );
  }

  @override
  Future<TrendingAllResponse> trendingAll(int page, String locale, String timeWindow, String apiKey) async {
    trendingAllPages.add(page);
    return TrendingAllResponse(
      page: page,
      trendingAll: [_trending(page * 1000 + 1), _trending(page * 1000 + 2)],
      totalResults: 60,
      totalPages: 5,
    );
  }

  @override
  Future<TvSeasonResponse> tvSeasonsDetails(int tvId, String locale, int seasonNumber) async {
    seasonNumbers.add(seasonNumber);
    return TvSeasonResponse(
      seasonDetails: [_episode(1), _episode(2), _episode(3)],
      airDate: null,
      name: 'Season $seasonNumber',
      overview: '',
      id: 900 + seasonNumber,
      posterPath: null,
      seasonNumber: seasonNumber,
      voteAverage: 0,
    );
  }
}

Future<void> _waitFor(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('Condition not met before deadline');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  group('Movie list blocs search pagination', () {
    final builders = <String, Bloc<MovieListEvent, MovieListState> Function(FakeApiClient)>{
      'popular': (api) => MoviePopularListBloc(const MovieListState.initial(), apiClient: api),
      'nowPlaying': (api) => NowPlayingMovieListBloc(const MovieListState.initial(), apiClient: api),
      'upcoming': (api) => UpcomingMovieListBloc(const MovieListState.initial(), apiClient: api),
      'topRated': (api) => TopRatedMovieListBloc(const MovieListState.initial(), apiClient: api),
    };

    for (final entry in builders.entries) {
      test('${entry.key} starts search at page 1 and paginates independently of browse page', () async {
        final api = FakeApiClient();
        final bloc = entry.value(api);

        bloc.add(const MovieListEventLoadNextPage(locale: 'en'));
        await _waitFor(() => bloc.state.movieContainer.currentPage == 1);
        expect(bloc.state.movieContainer.movies.map((m) => m.id), [1501, 1502]);

        bloc.add(const MovieListEventSearchMovie(query: 'hero'));
        bloc.add(const MovieListEventLoadNextPage(locale: 'en'));
        await _waitFor(() => bloc.state.searchMovieContainer.currentPage == 1);

        expect(api.searchMoviePages, [1]);
        expect(bloc.state.searchMovieContainer.movies.map((m) => m.id), [1001, 1002]);

        bloc.add(const MovieListEventLoadNextPage(locale: 'en'));
        await _waitFor(() => bloc.state.searchMovieContainer.currentPage == 2);

        expect(api.searchMoviePages, [1, 2]);
        expect(bloc.state.searchMovieContainer.movies.map((m) => m.id), [1001, 1002, 2001, 2002]);
        expect(bloc.state.movieContainer.movies.map((m) => m.id), [1501, 1502]);
        await bloc.close();
      });
    }
  });

  group('TV list blocs search pagination', () {
    test('onTheAir browse loads from onTheAir endpoint method', () async {
      final api = FakeApiClient();
      final bloc = TvOnTheAirListBloc(const TvListState.initial(), apiClient: api);

      bloc.add(const TvListEventLoadNextPage(locale: 'en'));
      await _waitFor(() => bloc.state.tvContainer.currentPage == 1);

      expect(api.onTheAirPages, [1]);
      expect(bloc.state.tvContainer.tvs.map((t) => t.id), [1501, 1502]);
      await bloc.close();
    });

    final builders = <String, Bloc<TvListEvent, TvListState> Function(FakeApiClient)>{
      'popular': (api) => TvPopularListBloc(const TvListState.initial(), apiClient: api),
      'topRated': (api) => TvTopRatedListBloc(const TvListState.initial(), apiClient: api),
      'airingToday': (api) => TvAiringTodayListBloc(const TvListState.initial(), apiClient: api),
      'onTheAir': (api) => TvOnTheAirListBloc(const TvListState.initial(), apiClient: api),
    };

    for (final entry in builders.entries) {
      test('${entry.key} starts search at page 1 and paginates independently of browse page', () async {
        final api = FakeApiClient();
        final bloc = entry.value(api);

        bloc.add(const TvListEventLoadNextPage(locale: 'en'));
        await _waitFor(() => bloc.state.tvContainer.currentPage == 1);
        expect(bloc.state.tvContainer.tvs.map((t) => t.id), [1501, 1502]);

        bloc.add(const TvListEventSearchTv(query: 'space'));
        bloc.add(const TvListEventLoadNextPage(locale: 'en'));
        await _waitFor(() => bloc.state.searchTvContainer.currentPage == 1);

        expect(api.searchTvPages, [1]);
        expect(bloc.state.searchTvContainer.tvs.map((t) => t.id), [1001, 1002]);

        bloc.add(const TvListEventLoadNextPage(locale: 'en'));
        await _waitFor(() => bloc.state.searchTvContainer.currentPage == 2);

        expect(api.searchTvPages, [1, 2]);
        expect(bloc.state.searchTvContainer.tvs.map((t) => t.id), [1001, 1002, 2001, 2002]);
        expect(bloc.state.tvContainer.tvs.map((t) => t.id), [1501, 1502]);
        await bloc.close();
      });
    }
  });

  test('PeopleListBloc search makes one request per page and does not mix in popular people', () async {
    final api = FakeApiClient();
    final bloc = PeopleListBloc(const PeopleListState.initial(), apiClient: api);

    bloc.add(PeopleListEventLoadNextPage(locale: 'en'));
    await _waitFor(() => bloc.state.peopleContainer.currentPage == 1);
    expect(bloc.state.peopleContainer.people.map((p) => p.id), [1000, 1001]);

    bloc.add(PeopleListEventSearchMovie(query: 'brad'));
    bloc.add(PeopleListEventLoadNextPage(locale: 'en'));
    await _waitFor(() => bloc.state.searchPeopleContainer.currentPage == 1);

    expect(api.searchPeoplePages, [1]);
    expect(bloc.state.searchPeopleContainer.people.map((p) => p.id), [10000, 10001]);

    bloc.add(PeopleListEventLoadNextPage(locale: 'en'));
    await _waitFor(() => bloc.state.searchPeopleContainer.currentPage == 2);

    expect(api.searchPeoplePages, [1, 2]);
    expect(bloc.state.searchPeopleContainer.people.map((p) => p.id), [10000, 10001, 20000, 20001]);
    expect(bloc.state.peopleContainer.people.map((p) => p.id), [1000, 1001]);
    await bloc.close();
  });

  test('TrendingListBloc loads pages beyond page 1', () async {
    final api = FakeApiClient();
    final bloc = TrendingListBloc(const TrendingListState.initial(), apiClient: api);

    bloc.add(TrendingListEventLoadAllThisWeek(locale: 'en'));
    await _waitFor(() => bloc.state.trendingListContainer.currentPage == 1);

    bloc.add(TrendingListEventLoadAllThisWeek(locale: 'en'));
    await _waitFor(() => bloc.state.trendingListContainer.currentPage == 2);

    expect(api.trendingAllPages, [1, 2]);
    expect(bloc.state.trendingListContainer.trendingAll.map((e) => e.id), [1001, 1002, 2001, 2002]);
    await bloc.close();
  });

  test('TvSeasonListBloc loads a season once and marks container complete without duplicates', () async {
    final api = FakeApiClient();
    final bloc = TvSeasonListBloc(const TvSeasonState.initial(), apiClient: api);

    bloc.add(const TvSeasonEventLoadNextPage(locale: 'en', tvId: 55, seasonNumber: 2));
    await _waitFor(() => bloc.state.tvSeasonContainer.isComplete);

    bloc.add(const TvSeasonEventLoadNextPage(locale: 'en', tvId: 55, seasonNumber: 2));
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(api.seasonNumbers, [2]);
    expect(bloc.state.tvSeasonContainer.seasonNumber, 2);
    expect(bloc.state.tvSeasonContainer.isComplete, isTrue);
    expect(bloc.state.tvSeasons.map((e) => e.id), [1, 2, 3]);
    await bloc.close();
  });
}
