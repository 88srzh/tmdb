import 'dart:async';

import 'package:comics_db_app/domain/api_client/account_api_client.dart';
import 'package:comics_db_app/domain/api_client/api_client_exception.dart';
import 'package:comics_db_app/domain/data_providers/session_data_provider.dart';
import 'package:comics_db_app/domain/blocs/auth/auth_bloc.dart';
import 'package:comics_db_app/domain/services/movie_service.dart';
import 'package:comics_db_app/domain/services/tv_service.dart';
import 'package:comics_db_app/ui/navigation/main_navigation.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAccountApiClient extends AccountApiClient {
  Object? error;
  final List<String> requestedSessions = [];

  @override
  Future<int> getAccountInfo(String sessionId) async {
    requestedSessions.add(sessionId);
    if (error != null) throw error!;
    return 42;
  }
}

class _FakeMovieService extends MovieService {
  Object? error;

  @override
  Future<void> updateFavoriteMovie({required int movieId, required bool isFavorite}) async {
    if (error != null) throw error!;
  }

  @override
  Future<void> updateWatchlistMovie({required int movieId, required bool isWatchlist}) async {
    if (error != null) throw error!;
  }
}

class _FakeTvService extends TvService {
  Object? error;

  @override
  Future<void> updateFavoriteTvs({required int tvId, required bool isFavorite}) async {
    if (error != null) throw error!;
  }

  @override
  Future<void> updateWatchlistTV({required int tvId, required bool isWatchlist}) async {
    if (error != null) throw error!;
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

Future<void> _expectStoredSessionCleared() async {
  const storage = FlutterSecureStorage();
  expect(await storage.read(key: Keys.sessionId), isNull);
  expect(await storage.read(key: Keys.accountId), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthBloc session validation on startup', () {
    test('clears revoked session keys and emits AuthUnauthorizedState', () async {
      FlutterSecureStorage.setMockInitialValues({'session_id': 'revoked', 'account_id': '7'});
      final accountApi = _FakeAccountApiClient()
        ..error = ApiClientException(ApiClientExceptionType.sessionExpired);
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        accountApiClient: accountApi,
      );
      await _waitFor(() => bloc.state is AuthUnauthorizedState);

      expect(accountApi.requestedSessions, ['revoked']);
      expect(bloc.state, isA<AuthUnauthorizedState>());
      await _expectStoredSessionCleared();
      await bloc.close();
    });

    test('keeps valid session and authorizes', () async {
      FlutterSecureStorage.setMockInitialValues({'session_id': 'valid', 'account_id': '7'});
      final accountApi = _FakeAccountApiClient();
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        accountApiClient: accountApi,
      );
      await _waitFor(() => bloc.state is AuthAuthorizedState);

      expect(accountApi.requestedSessions, ['valid']);
      const storage = FlutterSecureStorage();
      expect(await storage.read(key: Keys.sessionId), 'valid');
      expect(await storage.read(key: Keys.accountId), '7');
      await bloc.close();
    });

    test('does not clear stored session on network error', () async {
      FlutterSecureStorage.setMockInitialValues({'session_id': 'cached', 'account_id': '7'});
      final accountApi = _FakeAccountApiClient()
        ..error = ApiClientException(ApiClientExceptionType.network);
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        accountApiClient: accountApi,
      );
      await _waitFor(() => bloc.state is AuthAuthorizedState);

      const storage = FlutterSecureStorage();
      expect(await storage.read(key: Keys.sessionId), 'cached');
      await bloc.close();
    });

    test('guest session is authorized without calling /account', () async {
      FlutterSecureStorage.setMockInitialValues({'guest_session_id': 'guest-1'});
      final accountApi = _FakeAccountApiClient();
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        accountApiClient: accountApi,
      );
      await _waitFor(() => bloc.state is AuthAuthorizedState);

      expect(accountApi.requestedSessions, isEmpty);
      await bloc.close();
    });
  });

  group('Details cubits on sessionExpired', () {
    testWidgets('MovieDetailsCubit clears session and resets navigation to loader', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'session_id': 'stale', 'account_id': '7'});
      final service = _FakeMovieService()..error = ApiClientException(ApiClientExceptionType.sessionExpired);
      final cubit = MovieDetailsCubit(42, movieService: service);
      late BuildContext pageContext;

      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/details',
          routes: {
            MainNavigationRouteNames.loaderWidget: (_) => const Scaffold(body: Text('Loader route')),
            '/details': (_) => Builder(builder: (context) {
              pageContext = context;
              return const Scaffold(body: Text('Details'));
            }),
          },
        ),
      );
      await cubit.toggleFavoriteMovie(pageContext);
      await tester.pumpAndSettle();

      expect(find.text('Loader route'), findsOneWidget);
      expect(find.text('Details'), findsNothing);
      await _expectStoredSessionCleared();
      await cubit.close();
    });

    testWidgets('MovieDetailsCubit keeps session on network error', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'session_id': 'alive', 'account_id': '7'});
      final service = _FakeMovieService()..error = ApiClientException(ApiClientExceptionType.network);
      final cubit = MovieDetailsCubit(42, movieService: service);
      late BuildContext pageContext;

      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/details',
          routes: {
            MainNavigationRouteNames.loaderWidget: (_) => const Scaffold(body: Text('Loader route')),
            '/details': (_) => Builder(builder: (context) {
              pageContext = context;
              return const Scaffold(body: Text('Details'));
            }),
          },
        ),
      );
      await cubit.toggleFavoriteMovie(pageContext);
      await tester.pump();

      expect(find.text('Details'), findsOneWidget);
      const storage = FlutterSecureStorage();
      expect(await storage.read(key: Keys.sessionId), 'alive');
      await cubit.close();
    });

    testWidgets('TvDetailsCubit clears session and resets navigation on sessionExpired', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'session_id': 'stale-tv', 'account_id': '9'});
      final service = _FakeTvService()..error = ApiClientException(ApiClientExceptionType.sessionExpired);
      final cubit = TvDetailsCubit(55, tvService: service);
      late BuildContext pageContext;

      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/details',
          routes: {
            MainNavigationRouteNames.loaderWidget: (_) => const Scaffold(body: Text('Loader route')),
            '/details': (_) => Builder(builder: (context) {
              pageContext = context;
              return const Scaffold(body: Text('TV details'));
            }),
          },
        ),
      );
      await cubit.toggleWatchlistTV(pageContext);
      await tester.pumpAndSettle();

      expect(find.text('Loader route'), findsOneWidget);
      expect(find.text('TV details'), findsNothing);
      await _expectStoredSessionCleared();
      await cubit.close();
    });
  });
}
