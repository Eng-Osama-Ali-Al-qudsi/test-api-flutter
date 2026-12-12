import 'package:get_storage/get_storage.dart';

abstract interface class SessionStore {
  String? get accessToken;
  String? get refreshToken;
  String? get userEmail;
  int get revision;
  bool get hasSession;
  Future<void> save({
    required String accessToken,
    String? refreshToken,
    required String userEmail,
  });
  Future<void> clear();
}

class TokenStorageService implements SessionStore {
  TokenStorageService(this._box);
  final GetStorage _box;
  static const _key = 'auth_session';
  int _revision = 0;
  Map<dynamic, dynamic> get _session => _box.read<Map>(_key) ?? {};
  @override
  String? get accessToken => _session['accessToken'] as String?;
  @override
  String? get refreshToken => _session['refreshToken'] as String?;
  @override
  String? get userEmail => _session['userEmail'] as String?;
  @override
  int get revision => _revision;
  @override
  bool get hasSession => accessToken?.isNotEmpty ?? false;
  @override
  Future<void> save({
    required String accessToken,
    String? refreshToken,
    required String userEmail,
  }) async {
    _revision++;
    await _box.write(_key, {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'userEmail': userEmail,
    });
  }

  @override
  Future<void> clear() async {
    _revision++;
    await _box.remove(_key);
  }
}
