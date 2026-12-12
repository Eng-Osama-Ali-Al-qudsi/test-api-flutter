import 'package:dio/dio.dart';
import '../../../core/constants/api_config.dart';
import '../../../core/errors/api_error_handler.dart';
import '../domain/auth_repository_contract.dart';
import '../domain/auth_session.dart';

class AuthRepository implements AuthRepositoryContract {
  AuthRepository(this._dio);
  final Dio _dio;
  Options get _public => Options(extra: {'public': true});
  @override
  Future<AuthSession> login(String email, String password) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiConfig.login,
        data: {'email': email, 'password': password},
        options: _public,
      );
      return AuthSession.fromJson(response.data, fallbackEmail: email);
    } catch (e) {
      throw ApiErrorHandler.parse(e);
    }
  }

  @override
  Future<void> register(String email, String password) async {
    try {
      await _dio.post<dynamic>(
        ApiConfig.register,
        data: {'email': email, 'password': password},
        options: _public,
      );
    } catch (e) {
      throw ApiErrorHandler.parse(e);
    }
  }
}
