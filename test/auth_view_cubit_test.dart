import 'package:comics_db_app/domain/blocs/auth/auth_bloc.dart';
import 'package:comics_db_app/domain/blocs/auth/auth_view_cubit_state.dart';
import 'package:comics_db_app/ui/widgets/auth/auth_view_cubit.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('AuthViewCubit', () {
    test('emits success when AuthBloc is already authorized on creation',
        () async {
      final bloc = AuthBloc(AuthAuthorizedState());
      final cubit =
          AuthViewCubit(AuthViewCubitFormFillInProgressState(), bloc);

      expect(cubit.state, isA<AuthViewCubitSuccessAuthState>());

      await cubit.close();
      expect(cubit.isClosed, isTrue);
      await bloc.close();
    });

    test('stops listening to AuthBloc after initial authorized state',
        () async {
      final bloc = AuthBloc(AuthAuthorizedState());
      final cubit =
          AuthViewCubit(AuthViewCubitFormFillInProgressState(), bloc);

      bloc.add(const AuthEvent.logout());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, isA<AuthViewCubitSuccessAuthState>());

      await cubit.close();
      await bloc.close();
    });
  });
}
