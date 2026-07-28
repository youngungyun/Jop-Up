import 'dart:convert';

import '../auth_session.dart';

class AccessTokenClaims {
  const AccessTokenClaims({required this.role, required this.expiresAt});

  final UserRole role;
  final DateTime expiresAt;

  bool get isExpired => !expiresAt.isAfter(DateTime.now());

  static AccessTokenClaims? tryParse(String token) {
    final segments = token.split('.');
    if (segments.length != 3) return null;

    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(segments[1]))),
      );
      if (payload is! Map<String, Object?>) return null;

      final role = switch (payload['role']) {
        'WORKER' => UserRole.worker,
        'EMPLOYER' => UserRole.employer,
        _ => null,
      };
      final expirationSeconds = (payload['exp'] as num?)?.toInt();
      if (role == null || expirationSeconds == null) return null;

      return AccessTokenClaims(
        role: role,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(
          expirationSeconds * 1000,
          isUtc: true,
        ),
      );
    } on FormatException {
      return null;
    }
  }
}
