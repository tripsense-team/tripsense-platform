import 'app_user.dart';

/// All methods throw `AppFailure` (never raw Dio errors).
abstract interface class AuthRepository {
  /// Creates an unverified account; the backend emails a 6-digit code.
  Future<void> register({required String email, required String password});

  Future<void> verifyEmail({required String email, required String code});

  Future<void> resendCode({required String email});

  Future<AppUser> login({required String email, required String password});

  /// Native Google sheet then `POST /api/auth/google`; null when the traveler
  /// closes the sheet.
  Future<AppUser?> loginWithGoogle();

  /// Native Apple sheet then `POST /api/auth/apple`; null when closed.
  Future<AppUser?> loginWithApple();

  /// Restores a session from the persisted refresh cookie; null when none.
  Future<AppUser?> restoreSession();

  Future<void> forgotPassword({required String email});

  /// Checks a reset code without consuming it; a wrong code still counts
  /// against the server's attempt limit.
  Future<void> verifyResetCode({required String email, required String code});

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Signed-in user changes their own password (`PUT /api/auth/password`).
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Best effort: always clears local credentials.
  Future<void> logout();

  /// Revokes every session of the user on all devices, then clears local
  /// state. Throws `AppFailure` (and keeps the local session) on failure.
  Future<void> logoutAll();
}
