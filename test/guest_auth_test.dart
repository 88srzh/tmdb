import 'dart:async';

import 'package:comics_db_app/domain/api_client/account_api_client.dart';
import 'package:comics_db_app/domain/api_client/api_client_exception.dart';
import 'package:comics_db_app/domain/api_client/auth_api_client.dart';
import 'package:comics_db_app/domain/api_client/movie_and_tv_api_client.dart';
import 'package:comics_db_app/domain/blocs/account/account_bloc.dart';
import 'package:comics_db_app/domain/blocs/auth/auth_bloc.dart';
import 'package:comics_db_app/domain/blocs/auth/auth_view_cubit_state.dart';
import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/domain/data_providers/session_data_provider.dart';
import 'package:comics_db_app/domain/entity/account_details.dart';
import 'package:comics_db_app/ui/widgets/account/account_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/auth/auth_view_cubit.dart';
import 'package:comics_db_app/ui/widgets/auth/auth_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBuildContext extends Fake implements BuildContext {}

class _FakeSessionDataProvider extends SessionDataProvider {
  String? sessionId;
  int? accountId;
  String? guestSessionId;

  _FakeSessionDataProvider({this.guestSessionId});

  @override
  Future<String?> getSessionId() async => sessionId;

  @override
  Future<void> setSessionId(String value) async {
    sessionId = value;
  }

  @override
  Future<void> deleteSessionId() async {
    sessionId = null;
  }

  @override
  Future<int?> getAccountId() async => accountId;

  @override
  Future<void> setAccountId(int value) async {
    accountId = value;
  }

  @override
  Future<void> deleteAccountId() async {
    accountId = null;
  }

  @override
  Future<String?> getGuestSessionId() async => guestSessionId;

  @override
  Future<void> setGuestSessionId(String value) async {
    guestSessionId = value;
  }

  @override
  Future<void> deleteGuestSessionId() async {
    guestSessionId = null;
  }
}

class _FakeAuthApiClient extends AuthApiClient {
  Completer<String>? guestCompleter;
  Object? guestError;
  int guestAuthCalls = 0;

  @override
  Future<String> auth(
          {required String username, required String password}) async =>
      'regular-session';

  @override
  Future<String> guestAuth() async {
    guestAuthCalls++;
    if (guestError != null) throw guestError!;
    final completer = guestCompleter;
    if (completer != null) return completer.future;
    return 'guest-default';
  }
}

class _FakeAccountApiClient extends AccountApiClient {
  final bool allowAccountInfo;
  int getAccountInfoCalls = 0;

  _FakeAccountApiClient({this.allowAccountInfo = false});

  @override
  Future<int> getAccountInfo(String sessionId) async {
    getAccountInfoCalls++;
    if (allowAccountInfo) return 42;
    throw StateError('getAccountInfo must not be called for guest session');
  }
}

class _FakeMovieApiClient extends MovieAndTvApiClient {
  final List<String> accountDetailsSessions = [];

  @override
  Future<AccountDetails> accountDetails(String sessionId) async {
    accountDetailsSessions.add(sessionId);
    return AccountDetails.fromJson({
      'id': 1,
      'iso_639_1': 'en',
      'iso_3166_1': 'US',
      'name': 'User',
      'include_adult': false,
      'username': 'user',
      'avatar': {
        'gravatar': {'hash': ''},
        'tmdb': {'avatar_path': '/user.jpg'},
      },
    });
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
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthBloc guest login', () {
    test(
        'saves guestSessionId without touching /account or regular session keys',
        () async {
      final session = _FakeSessionDataProvider();
      final authApi = _FakeAuthApiClient();
      final accountApi = _FakeAccountApiClient();
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        sessionDataProvider: session,
        authApiClient: authApi,
        accountApiClient: accountApi,
      );
      await _waitFor(() => bloc.state is AuthUnauthorizedState);

      final states = <AuthState>[];
      final subscription = bloc.stream.listen(states.add);
      bloc.add(const GuestAuthLoginEvent());
      await _waitFor(() => states.any((s) => s is AuthAuthorizedState));

      expect(states.any((s) => s is AuthGuestState), isTrue);
      expect(states.last, isA<AuthAuthorizedState>());
      expect(session.guestSessionId, 'guest-default');
      expect(session.sessionId, isNull);
      expect(session.accountId, isNull);
      expect(accountApi.getAccountInfoCalls, 0);

      await subscription.cancel();
      await bloc.close();
    });

    test('restores guest session on restart and deletes it on logout',
        () async {
      FlutterSecureStorage.setMockInitialValues(
          {'guest_session_id': 'guest-persisted'});
      final authApi = _FakeAuthApiClient();
      final accountApi = _FakeAccountApiClient();
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        sessionDataProvider: SessionDataProvider(),
        authApiClient: authApi,
        accountApiClient: accountApi,
      );
      await _waitFor(() => bloc.state is AuthAuthorizedState);

      expect(bloc.state, isA<AuthAuthorizedState>());
      expect(authApi.guestAuthCalls, 0);
      expect(accountApi.getAccountInfoCalls, 0);

      bloc.add(const AuthEvent.logout());
      await _waitFor(() => bloc.state is AuthUnauthorizedState);

      const storage = FlutterSecureStorage();
      expect(await storage.read(key: Keys.guestSessionId), isNull);
      expect(await storage.read(key: Keys.sessionId), isNull);
      await bloc.close();
    });

    test('regular login clears a previous guest session', () async {
      final session = _FakeSessionDataProvider(guestSessionId: 'guest-old');
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        sessionDataProvider: session,
        authApiClient: _FakeAuthApiClient(),
        accountApiClient: _FakeAccountApiClient(allowAccountInfo: true),
      );
      await _waitFor(() => bloc.state is AuthAuthorizedState);

      bloc.add(const AuthEvent.login(login: 'user', password: 'pass'));
      await _waitFor(
          () => session.sessionId != null && session.guestSessionId == null);

      expect(session.sessionId, 'regular-session');
      expect(session.guestSessionId, isNull);
      await bloc.close();
    });
  });

  group('AuthViewCubit guest login', () {
    test(
        'notifies AuthBloc and emits progress then success after session is saved',
        () async {
      final session = _FakeSessionDataProvider();
      final authApi = _FakeAuthApiClient()
        ..guestCompleter = Completer<String>();
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        sessionDataProvider: session,
        authApiClient: authApi,
        accountApiClient: _FakeAccountApiClient(),
      );
      await _waitFor(() => bloc.state is AuthUnauthorizedState);
      final cubit = AuthViewCubit(AuthViewCubitFormFillInProgressState(), bloc);

      cubit.guestAuth();
      await _waitFor(() => cubit.state is AuthGuestProgressState);
      expect(session.guestSessionId, isNull);

      authApi.guestCompleter!.complete('guest-cubit');
      await _waitFor(() => cubit.state is AuthViewCubitSuccessAuthState);

      expect(session.guestSessionId, 'guest-cubit');
      expect(session.sessionId, isNull);

      await cubit.close();
      await bloc.close();
    });

    test('emits error state when guest session creation fails', () async {
      final session = _FakeSessionDataProvider();
      final authApi = _FakeAuthApiClient()
        ..guestError = ApiClientException(ApiClientExceptionType.network);
      final bloc = AuthBloc(
        AuthCheckStatusInProgressState(),
        sessionDataProvider: session,
        authApiClient: authApi,
        accountApiClient: _FakeAccountApiClient(),
      );
      await _waitFor(() => bloc.state is AuthUnauthorizedState);
      final cubit = AuthViewCubit(AuthViewCubitFormFillInProgressState(), bloc);

      cubit.guestAuth();
      await _waitFor(() => cubit.state is AuthViewCubitErrorState);

      expect((cubit.state as AuthViewCubitErrorState).errorMessage,
          'Server is not available. Check your internet connection');
      expect(session.guestSessionId, isNull);

      await cubit.close();
      await bloc.close();
    });
  });

  group('AccountDetailsCubit with guest session', () {
    test(
        'does not call /account when regular sessionId is missing and clears guest key on logout',
        () async {
      final session = _FakeSessionDataProvider(guestSessionId: 'guest-123');
      final api = _FakeMovieApiClient();
      final accountBloc = AccountBloc(const AccountDetailsState.initial(),
          apiClient: api, sessionDataProvider: session);
      final cubit = AccountDetailsCubit(
          accountBloc: accountBloc,
          movieAndTvApiClient: api,
          sessionDataProvider: session);

      await cubit.setupAccountDetails(_FakeBuildContext(), 'en');
      await cubit.loadAccountDetails(_FakeBuildContext());

      expect(api.accountDetailsSessions, isEmpty);
      expect(cubit.state.username, isEmpty);

      await cubit.logout();
      expect(session.guestSessionId, isNull);

      await cubit.close();
      await accountBloc.close();
    });
  });

  testWidgets(
      'Guest login button stays on auth screen until guest session is ready',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final session = _FakeSessionDataProvider();
    final authApi = _FakeAuthApiClient()..guestCompleter = Completer<String>();
    final authBloc = AuthBloc(
      AuthCheckStatusInProgressState(),
      sessionDataProvider: session,
      authApiClient: authApi,
      accountApiClient: _FakeAccountApiClient(),
    );
    await tester.runAsync(
        () => _waitFor(() => authBloc.state is AuthUnauthorizedState));
    final authCubit =
        AuthViewCubit(AuthViewCubitFormFillInProgressState(), authBloc);
    final themeBloc = ThemeBloc();

    await tester.pumpWidget(
      BlocProvider<ThemeBloc>.value(
        value: themeBloc,
        child: MaterialApp(
          initialRoute: '/auth',
          routes: {
            '/auth': (_) => BlocProvider<AuthViewCubit>.value(
                  value: authCubit,
                  child: const AuthWidget(),
                ),
            '/': (_) => const Scaffold(body: Text('Loader route')),
            '/main_screen': (_) => const Scaffold(body: Text('Main screen')),
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Guest login'));
    await tester.tap(find.text('Guest login'));
    await tester.runAsync(
        () => _waitFor(() => authCubit.state is AuthGuestProgressState));
    await tester.pump();

    expect(find.byType(AuthWidget), findsOneWidget);
    expect(find.text('Loader route'), findsNothing);
    expect(find.text('Main screen'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    authApi.guestCompleter!.complete('guest-widget');
    await tester.runAsync(
        () => _waitFor(() => session.guestSessionId != null));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(session.guestSessionId, 'guest-widget');
    expect(session.sessionId, isNull);
    expect(find.text('Loader route'), findsOneWidget);
    expect(find.text('Main screen'), findsNothing);

    await tester.runAsync(() async {
      await authCubit.close();
      await authBloc.close();
      await themeBloc.close();
    });
  });
}
