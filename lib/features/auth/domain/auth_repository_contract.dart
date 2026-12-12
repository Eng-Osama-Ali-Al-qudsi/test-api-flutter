import 'auth_session.dart';

abstract interface class AuthRepositoryContract {
  Future<AuthSession> login(String email, String password);
  Future<void> register(String email, String password);
}
