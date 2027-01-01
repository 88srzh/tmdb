import 'package:comics_db_app/domain/api_client/account_api_client.dart';
import 'package:comics_db_app/domain/api_client/api_client_exception.dart';
import 'package:comics_db_app/domain/data_providers/session_data_provider.dart';
import 'package:comics_db_app/domain/services/movie_service.dart';
import 'package:comics_db_app/domain/services/tv_service.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBuildContext extends Fake implements BuildContext {
  @override
  bool get mounted => false;
}

class _FakeSessionDataProvider extends SessionDataProvider {
  final String? sessionId;
  final int? accountId;

  _FakeSessionDataProvider({this.sessionId, this.accountId});

  @override
  Future<String?> getSessionId() async => sessionId;

  @override
  Future<int?> getAccountId() async => accountId;
}

class _FakeAccountApiClient extends AccountApiClient {
  final List<String> calls = [];
  Object? error;

  @override
  Future<int> markAsFavorite({
    required int accountId,
    required String sessionId,
    required MediaType mediaType,
    required int mediaId,
    required bool isFavorite,
  }) async {
    calls.add('favorite:$mediaType:$mediaId:$isFavorite');
    if (error != null) throw error!;
    return 1;
  }

  @override
  Future<int> markAsWatchlist({
    required int accountId,
    required String sessionId,
    required MediaType mediaType,
    required int mediaId,
    required bool isWatchlist,
  }) async {
    calls.add('watchlist:$mediaType:$mediaId:$isWatchlist');
    if (error != null) throw error!;
    return 1;
  }
}

class _FakeMovieService extends MovieService {
  Object? error;
  void Function()? onSuccess;
  final List<String> calls = [];

  @override
  Future<void> updateFavoriteMovie({required int movieId, required bool isFavorite}) async {
    calls.add('favorite:$isFavorite');
    if (error != null) throw error!;
    onSuccess?.call();
  }

  @override
  Future<void> updateWatchlistMovie({required int movieId, required bool isWatchlist}) async {
    calls.add('watchlist:$isWatchlist');
    if (error != null) throw error!;
    onSuccess?.call();
  }
}

class _FakeTvService extends TvService {
  Object? error;
  final List<String> calls = [];

  @override
  Future<void> updateFavoriteTvs({required int tvId, required bool isFavorite}) async {
    calls.add('favorite:$isFavorite');
    if (error != null) throw error!;
  }

  @override
  Future<void> updateWatchlistTV({required int tvId, required bool isWatchlist}) async {
    calls.add('watchlist:$isWatchlist');
    if (error != null) throw error!;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  final context = _FakeBuildContext();

  group('MovieService favorite/watchlist updates', () {
    test('throws sessionExpired and skips request when sessionId or accountId is null', () async {
      for (final session in [
        _FakeSessionDataProvider(sessionId: null, accountId: 1),
        _FakeSessionDataProvider(sessionId: 's', accountId: null),
        _FakeSessionDataProvider(sessionId: null, accountId: null),
      ]) {
        final api = _FakeAccountApiClient();
        final service = MovieService(sessionDataProvider: session, accountApiClient: api);

        await expectLater(
          service.updateFavoriteMovie(movieId: 1, isFavorite: true),
          throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.sessionExpired)),
        );
        await expectLater(
          service.updateWatchlistMovie(movieId: 1, isWatchlist: true),
          throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.sessionExpired)),
        );
        expect(api.calls, isEmpty);
      }
    });

    test('sends request when session and account exist', () async {
      final api = _FakeAccountApiClient();
      final service = MovieService(
        sessionDataProvider: _FakeSessionDataProvider(sessionId: 's', accountId: 7),
        accountApiClient: api,
      );

      await service.updateFavoriteMovie(movieId: 5, isFavorite: true);
      await service.updateWatchlistMovie(movieId: 5, isWatchlist: true);

      expect(api.calls, ['favorite:MediaType.movie:5:true', 'watchlist:MediaType.movie:5:true']);
    });
  });

  group('TvService favorite/watchlist updates', () {
    test('throws sessionExpired and skips request when sessionId or accountId is null', () async {
      for (final session in [
        _FakeSessionDataProvider(sessionId: null, accountId: 1),
        _FakeSessionDataProvider(sessionId: 's', accountId: null),
      ]) {
        final api = _FakeAccountApiClient();
        final service = TvService(sessionDataProvider: session, accountApiClient: api);

        await expectLater(
          service.updateFavoriteTvs(tvId: 1, isFavorite: true),
          throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.sessionExpired)),
        );
        await expectLater(
          service.updateWatchlistTV(tvId: 1, isWatchlist: true),
          throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.sessionExpired)),
        );
        expect(api.calls, isEmpty);
      }
    });

    test('sends request when session and account exist', () async {
      final api = _FakeAccountApiClient();
      final service = TvService(
        sessionDataProvider: _FakeSessionDataProvider(sessionId: 's', accountId: 7),
        accountApiClient: api,
      );

      await service.updateFavoriteTvs(tvId: 9, isFavorite: true);
      await service.updateWatchlistTV(tvId: 9, isWatchlist: false);

      expect(api.calls, ['favorite:MediaType.tv:9:true', 'watchlist:MediaType.tv:9:false']);
    });
  });

  group('MovieDetailsCubit toggles', () {
    test('updates state and data only after service succeeds', () async {
      final service = _FakeMovieService();
      final cubit = MovieDetailsCubit(42, movieService: service);
      var stateInsideRequest = true;
      service.onSuccess = () {
        stateInsideRequest = cubit.state.isFavorite;
      };

      await cubit.toggleFavoriteMovie(context);
      expect(stateInsideRequest, isFalse, reason: 'state must not change before request finishes');
      expect(cubit.state.isFavorite, isTrue);
      expect(cubit.data.favoriteData.isFavorite, isTrue);

      await cubit.toggleWatchlistMovie(context);
      expect(cubit.state.isWatchlist, isTrue);
      expect(cubit.data.watchlistData.isWatchlist, isTrue);

      await cubit.close();
    });

    test('keeps favorite and watchlist unchanged on ApiClientException and generic errors', () async {
      final service = _FakeMovieService()..error = ApiClientException(ApiClientExceptionType.sessionExpired);
      final cubit = MovieDetailsCubit(42, movieService: service);

      await cubit.toggleFavoriteMovie(context);
      await cubit.toggleWatchlistMovie(context);
      expect(cubit.state.isFavorite, isFalse);
      expect(cubit.data.favoriteData.isFavorite, isFalse);
      expect(cubit.state.isWatchlist, isFalse);
      expect(cubit.data.watchlistData.isWatchlist, isFalse);

      service.error = ApiClientException(ApiClientExceptionType.network);
      await cubit.toggleFavoriteMovie(context);
      await cubit.toggleWatchlistMovie(context);
      expect(cubit.state.isFavorite, isFalse);
      expect(cubit.state.isWatchlist, isFalse);

      service.error = StateError('unexpected');
      await cubit.toggleFavoriteMovie(context);
      await cubit.toggleWatchlistMovie(context);
      expect(cubit.state.isFavorite, isFalse);
      expect(cubit.state.isWatchlist, isFalse);

      await cubit.close();
    });
  });

  group('TvDetailsCubit toggles', () {
    test('updates state and data on success and keeps them on errors', () async {
      final service = _FakeTvService();
      final cubit = TvDetailsCubit(55, tvService: service);

      await cubit.toggleFavoriteTv(context);
      await cubit.toggleWatchlistTV(context);
      expect(cubit.state.isFavorite, isTrue);
      expect(cubit.data.favoriteData.isFavorite, isTrue);
      expect(cubit.state.isWatchlist, isTrue);
      expect(cubit.data.watchlistData.isWatchlist, isTrue);

      service.error = ApiClientException(ApiClientExceptionType.sessionExpired);
      await cubit.toggleFavoriteTv(context);
      await cubit.toggleWatchlistTV(context);
      expect(cubit.state.isFavorite, isTrue);
      expect(cubit.data.favoriteData.isFavorite, isTrue);
      expect(cubit.state.isWatchlist, isTrue);
      expect(cubit.data.watchlistData.isWatchlist, isTrue);

      service.error = ApiClientException(ApiClientExceptionType.network);
      await cubit.toggleFavoriteTv(context);
      await cubit.toggleWatchlistTV(context);
      expect(cubit.state.isFavorite, isTrue);
      expect(cubit.state.isWatchlist, isTrue);

      await cubit.close();
    });
  });
}
