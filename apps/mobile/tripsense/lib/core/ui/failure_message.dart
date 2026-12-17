import '../../l10n/gen/app_localizations.dart';
import '../errors/app_failure.dart';

/// Localized, user-safe text for [failure]. [unauthorized] lets login screens
/// say "wrong credentials" instead of "session expired".
String failureMessage(
  AppLocalizations l10n,
  AppFailure failure, {
  String? unauthorized,
}) {
  final server =
      _known(l10n, failure.serverMessage) ??
      _readable(l10n, failure.serverMessage);
  final base = switch (failure.code) {
    'DATE_CHANGE_BLOCKED' => l10n.errTripDatesHaveStops,
    _ => switch (failure.type) {
      AppFailureType.network => l10n.errNetwork,
      AppFailureType.timeout => l10n.errTimeout,
      AppFailureType.unauthorized => unauthorized ?? l10n.errUnauthorized,
      AppFailureType.forbidden => l10n.errForbidden,
      AppFailureType.notFound => l10n.errNotFound,
      AppFailureType.conflict => server ?? l10n.errConflict,
      AppFailureType.validation => server ?? l10n.errValidation,
      AppFailureType.rateLimited => l10n.errRateLimited,
      AppFailureType.server => l10n.errServer,
      AppFailureType.unknown => l10n.errUnknown,
    },
  };
  final incident = failure.incidentId;
  return incident == null ? base : '$base\n${l10n.errIncident(incident)}';
}

/// Sentences the backend sends without an error code, where a generic message
/// would leave the user not knowing what to do next.
String? _known(AppLocalizations l10n, String? message) => switch (message) {
  'Invalid verification code' => l10n.errCodeWrong,
  'Verification code has expired' => l10n.errCodeExpired,
  'Maximum verification attempts exceeded. Please request a new code.' =>
    l10n.errCodeTooManyTries,
  'User email is already verified' => l10n.errEmailAlreadyVerified,
  'Email is already registered' => l10n.errEmailTaken,
  _ => null,
};

final _vietnameseLetters = RegExp(
  '[àáảãạăằắẳẵặâầấẩẫậđèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵ]',
  caseSensitive: false,
  unicode: true,
);

/// The backend answers mostly in English. A Vietnamese screen shows a server
/// sentence only when it is Vietnamese, and the app's own wording otherwise.
String? _readable(AppLocalizations l10n, String? message) {
  if (message == null || !l10n.localeName.startsWith('vi')) return message;
  return _vietnameseLetters.hasMatch(message) ? message : null;
}
