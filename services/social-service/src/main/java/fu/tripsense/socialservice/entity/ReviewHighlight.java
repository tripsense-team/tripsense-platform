package fu.tripsense.socialservice.entity;

import java.util.Locale;

public enum ReviewHighlight {
  CLEAN,
  GREAT_LOCATION,
  GOOD_VALUE,
  FRIENDLY_STAFF,
  SCENIC,
  GOOD_FOOD,
  QUIET,
  FAMILY_FRIENDLY;

  public static ReviewHighlight parse(String raw) {
    if (raw == null || raw.isBlank()) {
      throw new IllegalArgumentException("Blank review highlight");
    }
    return ReviewHighlight.valueOf(raw.trim().toUpperCase(Locale.ROOT));
  }
}

