// Package imports:
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

// Project imports:
import 'package:comics_db_app/domain/api_client/movie_and_tv_api_client.dart';
import 'package:comics_db_app/domain/blocs/account/account_container.dart';
import 'package:comics_db_app/domain/data_providers/session_data_provider.dart';
import 'package:comics_db_app/domain/entity/account_details.dart';

part 'account_state.dart';

part 'account_event.dart';

part 'account_bloc.freezed.dart';

class AccountBloc extends Bloc<AccountDetailsEvent, AccountDetailsState> {
  final MovieAndTvApiClient _movieApiClient;
  final SessionDataProvider _sessionDataProvider;

  AccountBloc(
    super.initialState, {
    MovieAndTvApiClient? apiClient,
    SessionDataProvider? sessionDataProvider,
  })  : _movieApiClient = apiClient ?? MovieAndTvApiClient(),
        _sessionDataProvider = sessionDataProvider ?? SessionDataProvider() {
    on<AccountDetailsEvent>(((event, emit) async {
      if (event is AccountDetailsEventLoadReset) {
        await onAccountDetailsEventLoadReset(event, emit);
      } else if (event is AccountDetailsEventLoadDetails) {
        await onAccountDetailsEventLoadDetails(event, emit);
      } else if (event is AccountLogoutEvent) {
        await onAccountDetailsEventLoadReset(event, emit);
      }
    }), transformer: sequential());
  }

  Future<void> onAccountDetailsEventLoadReset(AccountDetailsEvent event, Emitter<AccountDetailsState> emit) async {
    emit(const AccountDetailsState.initial());
  }

  Future<void> onAccountDetailsEventLoadDetails(AccountDetailsEventLoadDetails event, Emitter<AccountDetailsState> emit) async {
    final sessionId = await _sessionDataProvider.getSessionId();
    if (sessionId == null) {
      emit(const AccountDetailsState.initial());
      return;
    }
    final details = await _movieApiClient.accountDetails(sessionId);
    emit(AccountDetailsState(accountDetailsContainer: AccountDetailsContainer(accountDetails: [details])));
  }
}
