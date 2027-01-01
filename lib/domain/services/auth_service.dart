// Project imports:
import 'package:comics_db_app/domain/api_client/account_api_client.dart';
import 'package:comics_db_app/domain/api_client/auth_api_client.dart';
import 'package:comics_db_app/domain/data_providers/session_data_provider.dart';

class AuthService {
  // TODO: if token expired do logout and redirect to some screen that will say that token expired
  final SessionDataProvider _sessionDataProvider;
  final _authApiClient = AuthApiClient();
  final _accountApiClient = AccountApiClient();

  AuthService({SessionDataProvider? sessionDataProvider})
      : _sessionDataProvider = sessionDataProvider ?? SessionDataProvider();

  Future<bool> isAuth() async {
    final sessionId = await _sessionDataProvider.getSessionId();
    final isAuth = sessionId != null;
    return isAuth;
  }

  Future<void> login(String login, String password) async {
    final sessionId =
        await _authApiClient.auth(username: login, password: password);
    final accountId = await _accountApiClient.getAccountInfo(sessionId);
    await _sessionDataProvider.setSessionId(sessionId);
    await _sessionDataProvider.setAccountId(accountId);
  }

  Future<void> logout() async {
    await _sessionDataProvider.deleteSessionId();
    await _sessionDataProvider.deleteAccountId();
  }
}
