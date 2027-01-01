import 'dart:async';

import 'package:comics_db_app/domain/api_client/account_api_client.dart';
import 'package:comics_db_app/domain/api_client/movie_and_tv_api_client.dart';
import 'package:comics_db_app/domain/blocs/account/account_bloc.dart';
import 'package:comics_db_app/domain/blocs/auth/auth_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/favorite_movies_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/movie_popular_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/watchlist_movie_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/favorite_tv_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_popular_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/tv/watchlist_tv_list_bloc.dart';
import 'package:comics_db_app/domain/data_providers/session_data_provider.dart';
import 'package:comics_db_app/domain/entity/account_details.dart';
import 'package:comics_db_app/domain/entity/movie.dart';
import 'package:comics_db_app/domain/entity/movie_response.dart';
import 'package:comics_db_app/domain/entity/tv.dart';
import 'package:comics_db_app/domain/entity/tv_response.dart';
import 'package:comics_db_app/ui/widgets/account/account_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/favorite_screen/movie/favorite_movie_list_cubit.dart';
import 'package:comics_db_app/ui/widgets/favorite_screen/tv/favorite_tv_list_cubit.dart';
import 'package:comics_db_app/ui/widgets/watchlist/movie/watchlist_movie_list_cubit.dart';
import 'package:comics_db_app/ui/widgets/watchlist/tv/watchlist_tv_list_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBuildContext extends Fake implements BuildContext {}

class _FakeAccountApiClient extends AccountApiClient {
  @override
  Future<int> getAccountInfo(String sessionId) async => 1;
}

class _FakeSessionDataProvider extends SessionDataProvider {
  String? sessionId;
  int? accountId;
  bool deleted = false;

  _FakeSessionDataProvider(this.sessionId, [this.accountId]);

  @override
  Future<String?> getSessionId() async => sessionId;

  @override
  Future<int?> getAccountId() async => accountId;

  @override
  Future<void> deleteSessionId() async {
    sessionId = null;
    deleted = true;
  }

  @override
  Future<void> deleteAccountId() async {
    accountId = null;
    deleted = true;
  }
}

AccountDetails _details(int id, String name, String username) {
  return AccountDetails.fromJson({
    'id': id,
    'iso_639_1': 'en',
    'iso_3166_1': 'US',
    'name': name,
    'include_adult': false,
    'username': username,
    'avatar': {
      'gravatar': {'hash': ''},
      'tmdb': {'avatar_path': '/$username.jpg'},
    },
  });
}

class _FakeApiClient extends MovieAndTvApiClient {
  final Map<String, List<int>> favoriteMovieIdsBySession = {};
  final Map<String, List<int>> watchlistMovieIdsBySession = {};
  final Map<String, List<int>> favoriteTvIdsBySession = {};
  final Map<String, List<int>> watchlistTvIdsBySession = {};
  Completer<AccountDetails>? accountDetailsCompleter;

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

  MovieResponse _movieResponse(List<int>? ids) {
    final list = (ids ?? const <int>[]).map(_movie).toList();
    return MovieResponse(page: 1, movies: list, totalResults: list.length, totalPages: 1);
  }

  TVResponse _tvResponse(List<int>? ids) {
    final list = (ids ?? const <int>[]).map(_tv).toList();
    return TVResponse(page: 1, tvs: list, totalResults: list.length, totalPages: 1);
  }

  @override
  Future<AccountDetails> accountDetails(String sessionId) async {
    final pending = accountDetailsCompleter;
    if (pending != null) return pending.future;
    return sessionId == 'session-b'
        ? _details(2, 'User B', 'user_b')
        : _details(1, 'User A', 'user_a');
  }

  @override
  Future<MovieResponse> favoriteMoviesList(int page, String locale, String apiKey, String? sessionId, int? accountId, int totalResults) async =>
      _movieResponse(favoriteMovieIdsBySession[sessionId]);

  @override
  Future<MovieResponse> watchlistMoviesList(int page, String locale, String apiKey, String? sessionId, int? accountId, int totalResults) async =>
      _movieResponse(watchlistMovieIdsBySession[sessionId]);

  @override
  Future<TVResponse> favoriteTvsList(int page, String locale, String apiKey, String? sessionId, int? accountId, int totalResults) async =>
      _tvResponse(favoriteTvIdsBySession[sessionId]);

  @override
  Future<TVResponse> watchlistTvsList(int page, String locale, String apiKey, String? sessionId, int? accountId, int totalResults) async =>
      _tvResponse(watchlistTvIdsBySession[sessionId]);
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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));

  group('AuthBloc logout', () {
    test('deletes session keys and emits AuthUnauthorizedState', () async {
      FlutterSecureStorage.setMockInitialValues({'session_id': 'session-a', 'account_id': '1'});
      final bloc = AuthBloc(AuthCheckStatusInProgressState(), accountApiClient: _FakeAccountApiClient());
      await _waitFor(() => bloc.state is AuthAuthorizedState);

      bloc.add(const AuthEvent.logout());
      await _waitFor(() => bloc.state is AuthUnauthorizedState);

      expect(bloc.state, isA<AuthUnauthorizedState>());
      const storage = FlutterSecureStorage();
      expect(await storage.read(key: Keys.sessionId), isNull);
      expect(await storage.read(key: Keys.accountId), isNull);
      await bloc.close();
    });
  });

  group('AccountDetailsCubit user switch and logout', () {
    test('reloads profile for user B with same locale and resets state on logout', () async {
      final session = _FakeSessionDataProvider('session-a', 1);
      final api = _FakeApiClient();
      final accountBloc = AccountBloc(const AccountDetailsState.initial(), apiClient: api, sessionDataProvider: session);
      final cubit = AccountDetailsCubit(accountBloc: accountBloc, movieAndTvApiClient: api, sessionDataProvider: session);

      final context = _FakeBuildContext();
      await cubit.setupAccountDetails(context, 'en');
      expect(cubit.state.username, 'user_a');
      expect(cubit.state.name, 'User A');
      expect(cubit.state.avatarPath, '/user_a.jpg');

      session.sessionId = 'session-b';
      session.accountId = 2;
      await cubit.setupAccountDetails(context, 'en');
      expect(cubit.state.username, 'user_b');
      expect(cubit.state.name, 'User B');
      expect(cubit.state.avatarPath, '/user_b.jpg');
      expect(cubit.state.localeTag, 'en');

      await cubit.logout();
      expect(session.deleted, isTrue);
      expect(session.sessionId, isNull);
      expect(session.accountId, isNull);
      expect(cubit.state.username, '');
      expect(cubit.state.name, '');
      expect(cubit.state.avatarPath, '');
      expect(cubit.state.localeTag, '');
      expect(cubit.accountDetailsData.userName, '');

      await cubit.close();
      await accountBloc.close();
    });

    test('ignores in-flight profile response completing after logout', () async {
      final session = _FakeSessionDataProvider('session-a', 1);
      final api = _FakeApiClient();
      final completer = Completer<AccountDetails>();
      api.accountDetailsCompleter = completer;
      final accountBloc = AccountBloc(const AccountDetailsState.initial(), apiClient: api, sessionDataProvider: session);
      final cubit = AccountDetailsCubit(accountBloc: accountBloc, movieAndTvApiClient: api, sessionDataProvider: session);

      final loadFuture = cubit.setupAccountDetails(_FakeBuildContext(), 'en');
      await _waitFor(() => api.accountDetailsCompleter != null);
      await cubit.logout();
      api.accountDetailsCompleter = null;
      completer.complete(_details(1, 'User A', 'user_a'));
      await loadFuture;

      expect(cubit.state.username, '');
      expect(cubit.state.id, 0);

      await cubit.close();
      await accountBloc.close();
    });

    test('updateAccountWidget refreshes both cubit and AccountBloc states', () async {
      final session = _FakeSessionDataProvider('session-a', 1);
      final api = _FakeApiClient();
      final accountBloc = AccountBloc(const AccountDetailsState.initial(), apiClient: api, sessionDataProvider: session);
      final cubit = AccountDetailsCubit(accountBloc: accountBloc, movieAndTvApiClient: api, sessionDataProvider: session);

      session.sessionId = 'session-b';
      cubit.updateAccountWidget('en');

      await _waitFor(() => cubit.state.username == 'user_b' && accountBloc.state.details.isNotEmpty);
      expect(accountBloc.state.details.single.username, 'user_b');
      expect(cubit.state.username, 'user_b');

      await cubit.close();
      await accountBloc.close();
    });
  });

  group('Favorite and Watchlist cubits refresh with unchanged locale', () {
    test('FavoriteMovieListCubit reloads on same-locale setup and resets on switch', () async {
      final session = _FakeSessionDataProvider('session-a', 1);
      final api = _FakeApiClient()
        ..favoriteMovieIdsBySession['session-a'] = [10]
        ..favoriteMovieIdsBySession['session-b'] = [20];
      final bloc = FavoriteMovieListBloc(const MovieListState.initial(), apiClient: api, sessionDataProvider: session);
      final cubit = FavoriteMovieListCubit(favoriteMovieListBloc: bloc);
      await Future<void>.delayed(Duration.zero);

      cubit.setupFavoriteMovieLocale('en');
      await _waitFor(() => cubit.state.movies.map((m) => m.id).join() == '10');

      api.favoriteMovieIdsBySession['session-a'] = [10, 11];
      cubit.setupFavoriteMovieLocale('en');
      await _waitFor(() => cubit.state.movies.map((m) => m.id).join() == '1011');

      session.sessionId = 'session-b';
      session.accountId = 2;
      cubit.setupFavoriteMovieLocale('en');
      await _waitFor(() => cubit.state.movies.map((m) => m.id).join() == '20');

      cubit.reset();
      expect(cubit.state.movies, isEmpty);
      expect(cubit.state.localeTag, '');

      await cubit.close();
      await bloc.close();
    });

    test('FavoriteTvListCubit reloads on same-locale setup', () async {
      final session = _FakeSessionDataProvider('session-a', 1);
      final api = _FakeApiClient()..favoriteTvIdsBySession['session-a'] = [5];
      final bloc = FavoriteTvListBloc(const TvListState.initial(), apiClient: api, sessionDataProvider: session);
      final cubit = FavoriteTvListCubit(favoriteTvListBloc: bloc);
      await Future<void>.delayed(Duration.zero);

      cubit.setupFavoriteTvLocale('en');
      await _waitFor(() => cubit.state.tvs.map((t) => t.id).join() == '5');

      api.favoriteTvIdsBySession['session-a'] = [5, 6];
      cubit.setupFavoriteTvLocale('en');
      await _waitFor(() => cubit.state.tvs.map((t) => t.id).join() == '56');

      await cubit.close();
      await bloc.close();
    });

    test('WatchlistMovieCubit reloads on same-locale setup', () async {
      final session = _FakeSessionDataProvider('session-a', 1);
      final api = _FakeApiClient()
        ..watchlistMovieIdsBySession['session-a'] = [7]
        ..watchlistMovieIdsBySession['session-b'] = [8];
      final bloc = WatchlistMovieBloc(const MovieListState.initial(), apiClient: api, sessionDataProvider: session);
      final cubit = WatchlistMovieCubit(watchlistBloc: bloc);
      await Future<void>.delayed(Duration.zero);

      cubit.setupWatchlistLocale('en');
      await _waitFor(() => cubit.state.movies.map((m) => m.id).join() == '7');

      session.sessionId = 'session-b';
      cubit.setupWatchlistLocale('en');
      await _waitFor(() => cubit.state.movies.map((m) => m.id).join() == '8');

      await cubit.close();
      await bloc.close();
    });

    test('WatchlistTVCubit reloads on same-locale setup', () async {
      final session = _FakeSessionDataProvider('session-a', 1);
      final api = _FakeApiClient()
        ..watchlistTvIdsBySession['session-a'] = [3]
        ..watchlistTvIdsBySession['session-b'] = [4];
      final bloc = WatchlistTVBloc(const TvListState.initial(), apiClient: api, sessionDataProvider: session);
      final cubit = WatchlistTVCubit(watchlistBloc: bloc);
      await Future<void>.delayed(Duration.zero);

      cubit.setupWatchlistLocale('en');
      await _waitFor(() => cubit.state.tvs.map((t) => t.id).join() == '3');

      session.sessionId = 'session-b';
      cubit.setupWatchlistLocale('en');
      await _waitFor(() => cubit.state.tvs.map((t) => t.id).join() == '4');

      await cubit.close();
      await bloc.close();
    });
  });
}