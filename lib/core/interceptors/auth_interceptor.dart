import 'package:dio/dio.dart';
import '../../features/auth/domain/auth_session.dart';
import '../constants/api_config.dart';
import '../services/token_storage_service.dart';

enum _RefreshOutcome { refreshed, rejected, transient }

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.store,
    required this.onExpired,
  });
  final Dio dio;
  final Dio refreshDio;
  final SessionStore store;
  final void Function() onExpired;
  Future<_RefreshOutcome>? _refreshing;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra.containsKey('expectedAccount') &&
        (!store.hasSession ||
            options.extra['expectedAccount'] !=
                store.userEmail?.trim().toLowerCase())) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          message: 'Account changed',
        ),
      );
      return;
    }
    if (options.extra['public'] != true) {
      final token = store.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      options.extra['sessionRevision'] = store.revision;
    }
    handler.next(options);
  }

  Future<_RefreshOutcome> _refresh(int revision) async {
    final refresh = store.refreshToken;
    if (!ApiConfig.refreshEnabled || refresh == null || refresh.isEmpty) {
      return _RefreshOutcome.rejected;
    }
    try {
      final response = await refreshDio.post<dynamic>(
        ApiConfig.refresh,
        data: {'refreshToken': refresh},
      );
      if (store.revision != revision) return _RefreshOutcome.transient;
      final session = AuthSession.fromJson(
        response.data,
        fallbackEmail: store.userEmail ?? '',
      );
      await store.save(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken ?? refresh,
        userEmail: session.email,
      );
      return _RefreshOutcome.refreshed;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      return {400, 401, 403}.contains(code)
          ? _RefreshOutcome.rejected
          : _RefreshOutcome.transient;
    } catch (_) {
      return _RefreshOutcome.transient;
    }
  }

  Future<void> _expire(int revision) async {
    if (store.revision != revision || !store.hasSession) return;
    await store.clear();
    if (!store.hasSession) onExpired();
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 || request.extra['public'] == true) {
      handler.next(err);
      return;
    }
    final revision = request.extra['sessionRevision'];
    if (revision is! int || !store.hasSession) {
      handler.next(err);
      return;
    }
    try {
      // Never retry a request with credentials from a different session.
      if (revision != store.revision) {
        handler.next(err);
        return;
      }
      if (request.extra['retried'] == true) {
        await _expire(revision);
        handler.next(err);
        return;
      }
      final future = _refreshing ??= _refresh(revision);
      _RefreshOutcome outcome;
      try {
        outcome = await future;
      } finally {
        if (identical(_refreshing, future)) _refreshing = null;
      }
      if (outcome != _RefreshOutcome.refreshed) {
        if (outcome == _RefreshOutcome.rejected) await _expire(revision);
        handler.next(err);
        return;
      }
      if (!store.hasSession || store.revision != revision + 1) {
        handler.next(err);
        return;
      }
      request.extra['retried'] = true;
      request.headers['Authorization'] = 'Bearer ${store.accessToken}';
      final response = await dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    } catch (_) {
      handler.next(err);
    }
  }
}
