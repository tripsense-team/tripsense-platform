package fu.tripsense.socialservice.entity;

import java.util.Locale;

public enum ReviewCompanionType {
  SOLO,
  COUPLE,
  FAMILY,
  FRIENDS,
  BUSINESS;

  public static ReviewCompanionType parseOptional(String raw) {
    if (raw == null || raw.isBlank()) {
      return null;
    }
    return ReviewCompanionType.valueOf(raw.trim().toUpperCase(Locale.ROOT));
  }
}

