// Package imports:
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

// Project imports:
import 'package:comics_db_app/domain/api_client/account_api_client.dart';
import 'package:comics_db_app/domain/api_client/api_client_exception.dart';
import 'package:comics_db_app/domain/api_client/auth_api_client.dart';
import 'package:comics_db_app/domain/data_providers/session_data_provider.dart';

part 'auth_bloc.freezed.dart';
part 'auth_state.dart';
part 'auth_event.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SessionDataProvider _sessionDataProvider;
  final AuthApiClient _authApiClient;
  final AccountApiClient _accountApiClient;

  AuthBloc(
    super.initialState, {
    SessionDataProvider? sessionDataProvider,
    AuthApiClient? authApiClient,
    AccountApiClient? accountApiClient,
  })  : _sessionDataProvider = sessionDataProvider ?? SessionDataProvider(),
        _authApiClient = authApiClient ?? AuthApiClient(),
        _accountApiClient = accountApiClient ?? AccountApiClient() {
    on<AuthEvent>(((event, emit) async {
      if (event is AuthCheckStatusEvent) {
        await onAuthCheckStatusEvent(event, emit);
      } else if (event is AuthLoginEvent) {
        await onAuthLoginEvent(event, emit);
      } else if (event is GuestAuthLoginEvent) {
        await onGuestAuthLoginEvent(event, emit);
      } else if (event is AuthLogOutEvent) {
        await onAuthLogoutEvent(event, emit);
      }
    }), transformer: sequential());
    add(const AuthCheckStatusEvent());
  }

  Future<void> onAuthCheckStatusEvent(
      AuthCheckStatusEvent event, Emitter<AuthState> emit) async {
    emit(AuthInProgressState());
    final sessionId = await _sessionDataProvider.getSessionId();
    final guestSessionId = await _sessionDataProvider.getGuestSessionId();
    if (sessionId != null && !await _isSessionValid(sessionId)) {
      await _sessionDataProvider.deleteSessionId();
      await _sessionDataProvider.deleteAccountId();
      emit(guestSessionId != null
          ? AuthAuthorizedState()
          : AuthUnauthorizedState());
      return;
    }
    final isAuthorized = sessionId != null || guestSessionId != null;
    final newState =
        isAuthorized ? AuthAuthorizedState() : AuthUnauthorizedState();
    emit(newState);
  }

  Future<bool> _isSessionValid(String sessionId) async {
    try {
      await _accountApiClient.getAccountInfo(sessionId);
      return true;
    } on ApiClientException catch (e) {
      return e.type != ApiClientExceptionType.sessionExpired &&
          e.type != ApiClientExceptionType.auth;
    } catch (_) {
      return true;
    }
  }

  Future<void> onAuthLoginEvent(
      AuthLoginEvent event, Emitter<AuthState> emit) async {
    try {
      emit(AuthInProgressState());
      final sessionId = await _authApiClient.auth(
          username: event.login, password: event.password);
      final accountId = await _accountApiClient.getAccountInfo(sessionId);
      await _sessionDataProvider.setSessionId(sessionId);
      await _sessionDataProvider.setAccountId(accountId);
      await _sessionDataProvider.deleteGuestSessionId();
      emit(AuthAuthorizedState());
    } catch (e) {
      emit(AuthFailureState(e));
    }
  }

  Future<void> onGuestAuthLoginEvent(
      GuestAuthLoginEvent event, Emitter<AuthState> emit) async {
    try {
      emit(AuthGuestState());
      final guestSessionId = await _authApiClient.guestAuth();
      await _sessionDataProvider.setGuestSessionId(guestSessionId);
      emit(AuthAuthorizedState());
    } catch (e) {
      emit(AuthFailureState(e));
    }
  }

  Future<void> onAuthLogoutEvent(
      AuthLogOutEvent event, Emitter<AuthState> emit) async {
    try {
      await _sessionDataProvider.deleteSessionId();
      await _sessionDataProvider.deleteAccountId();
      await _sessionDataProvider.deleteGuestSessionId();
      emit(AuthUnauthorizedState());
    } catch (e) {
      emit(AuthFailureState(e));
    }
  }
}
