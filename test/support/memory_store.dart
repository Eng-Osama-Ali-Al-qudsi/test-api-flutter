import 'package:test_api_flutter/core/services/token_storage_service.dart';

class MemoryStore implements SessionStore {
  @override
  String? accessToken;
  @override
  String? refreshToken;
  @override
  String? userEmail;
  @override
  int revision = 0;
  @override
  bool get hasSession => accessToken?.isNotEmpty ?? false;
  @override
  Future<void> save({
    required String accessToken,
    String? refreshToken,
    required String userEmail,
  }) async {
    revision++;
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.userEmail = userEmail;
  }

  @override
  Future<void> clear() async {
    revision++;
    accessToken = null;
    refreshToken = null;
    userEmail = null;
  }
}
