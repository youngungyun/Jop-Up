import 'package:flutter/foundation.dart';
import 'package:flutter_naver_login/flutter_naver_login.dart';
import 'package:flutter_naver_login/interface/types/naver_login_status.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import '../auth_session.dart';

abstract interface class SocialAuthRepository {
  Future<String> login(AuthProvider provider, {bool signupIntent = false});

  Future<void> logout(AuthProvider provider);
}

class SocialLoginException implements Exception {
  const SocialLoginException(this.message);

  final String message;

  @override
  String toString() => 'SocialLoginException: $message';
}

class MockSocialAuthRepository implements SocialAuthRepository {
  const MockSocialAuthRepository();

  @override
  Future<String> login(
    AuthProvider provider, {
    bool signupIntent = false,
  }) async {
    return signupIntent ? 'mock-signup-provider-token' : 'mock-provider-token';
  }

  @override
  Future<void> logout(AuthProvider provider) async {}
}

class KakaoNaverSocialAuthRepository implements SocialAuthRepository {
  const KakaoNaverSocialAuthRepository();

  @override
  Future<String> login(
    AuthProvider provider, {
    bool signupIntent = false,
  }) async {
    _debugAuth(
      'Social login started: provider=${provider.name}, '
      'intent=${signupIntent ? 'signup' : 'login'}',
    );
    try {
      return await switch (provider) {
        AuthProvider.kakao => _loginWithKakao(),
        AuthProvider.naver => _loginWithNaver(),
      };
    } catch (error) {
      _debugAuth(
        'Social login failed: provider=${provider.name}, '
        'errorType=${error.runtimeType}, detail=$error',
      );
      rethrow;
    }
  }

  Future<String> _loginWithKakao() async {
    OAuthToken token;
    var usedKakaoTalk = false;
    if (await isKakaoTalkInstalled()) {
      try {
        usedKakaoTalk = true;
        token = await UserApi.instance.loginWithKakaoTalk();
      } catch (_) {
        usedKakaoTalk = false;
        token = await UserApi.instance.loginWithKakaoAccount();
      }
    } else {
      token = await UserApi.instance.loginWithKakaoAccount();
    }

    var idToken = token.idToken;
    if ((idToken == null || idToken.isEmpty) && usedKakaoTalk) {
      _debugAuth(
        'KakaoTalk login returned no ID token; retrying with Kakao Account.',
      );
      token = await UserApi.instance.loginWithKakaoAccount();
      idToken = token.idToken;
    }
    _debugAuth(
      'Kakao ID token issued: present=${idToken != null}, '
      'length=${idToken?.length ?? 0}',
    );
    if (idToken == null || idToken.isEmpty) {
      throw const SocialLoginException(
        '카카오 OpenID Connect가 활성화되지 않아 ID 토큰을 받지 못했습니다.',
      );
    }
    return idToken;
  }

  Future<String> _loginWithNaver() async {
    final result = await FlutterNaverLogin.logIn();
    if (result.status != NaverLoginStatus.loggedIn) {
      throw const SocialLoginException('네이버 로그인이 완료되지 않았습니다.');
    }

    final token = await FlutterNaverLogin.getCurrentAccessToken();
    _debugAuth(
      'Naver access token issued: valid=${token.isValid()}, '
      'length=${token.accessToken.length}',
    );
    if (!token.isValid() || token.accessToken.isEmpty) {
      throw const SocialLoginException('유효한 네이버 access token이 없습니다.');
    }
    return token.accessToken;
  }

  @override
  Future<void> logout(AuthProvider provider) async {
    switch (provider) {
      case AuthProvider.kakao:
        await UserApi.instance.logout();
      case AuthProvider.naver:
        await FlutterNaverLogin.logOut();
    }
  }
}

void _debugAuth(String message) {
  if (kDebugMode) {
    debugPrint('[Auth] $message');
  }
}
