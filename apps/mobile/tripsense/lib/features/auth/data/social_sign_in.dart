import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/config/app_config.dart';

/// What Apple returns for one sign-in; the name only comes the first time.
class AppleSignInResult {
  const AppleSignInResult({
    required this.identityToken,
    required this.nonce,
    this.givenName,
    this.familyName,
  });

  final String identityToken;

  /// The raw nonce; Apple got its SHA-256, the backend checks it again.
  final String nonce;
  final String? givenName;
  final String? familyName;
}

/// The two native sign-in sheets. Each returns null when the traveler closes
/// the sheet, and throws for anything else (the repository maps that).
abstract interface class SocialSignIn {
  Future<String?> googleIdToken();

  Future<AppleSignInResult?> apple();

  /// Apple's sheet exists on iOS only.
  bool get appleAvailable;
}

final socialSignInProvider = Provider<SocialSignIn>(
  (ref) => PlatformSocialSignIn(ref.watch(appConfigProvider)),
);

class PlatformSocialSignIn implements SocialSignIn {
  PlatformSocialSignIn(this._config);

  final AppConfig _config;
  Future<void>? _initialized;

  Future<void> _init() => _initialized ??= GoogleSignIn.instance.initialize(
    clientId:
        defaultTargetPlatform == TargetPlatform.iOS &&
            _config.googleIosClientId.isNotEmpty
        ? _config.googleIosClientId
        : null,
    // The web client ID: both platforms then mint tokens for the audience the
    // backend already trusts.
    serverClientId: _config.googleServerClientId.isEmpty
        ? null
        : _config.googleServerClientId,
  );

  @override
  bool get appleAvailable => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<String?> googleIdToken() async {
    await _init();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<AppleSignInResult?> apple() async {
    final nonce = _randomNonce();
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256.convert(utf8.encode(nonce)).toString(),
      );
      return AppleSignInResult(
        identityToken: credential.identityToken ?? '',
        nonce: nonce,
        givenName: credential.givenName,
        familyName: credential.familyName,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }

  static String _randomNonce() {
    final random = Random.secure();
    return base64UrlEncode(List.generate(32, (_) => random.nextInt(256)));
  }
}
