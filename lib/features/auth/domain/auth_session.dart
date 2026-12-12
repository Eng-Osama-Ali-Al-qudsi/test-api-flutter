class AuthSession {
  const AuthSession({
    required this.accessToken,
    this.refreshToken,
    required this.email,
  });
  final String accessToken;
  final String? refreshToken;
  final String email;

  factory AuthSession.fromJson(Object? json, {required String fallbackEmail}) {
    if (json is! Map) throw const FormatException('Expected token object');
    final nested = json['data'] ?? json['result'];
    final map = nested is Map ? nested : json;
    final access =
        map['accessToken'] ??
        map['AccessToken'] ??
        map['access_token'] ??
        map['token'] ??
        map['Token'];
    final refresh =
        map['refreshToken'] ?? map['RefreshToken'] ?? map['refresh_token'];
    final email = map['userEmail'] ?? map['email'] ?? map['Email'];
    if (access is! String || access.trim().isEmpty) {
      throw const FormatException('Missing access token');
    }
    return AuthSession(
      accessToken: access,
      refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
      email: email is String && email.isNotEmpty ? email : fallbackEmail,
    );
  }
}
