package fu.tripsense.tripservice.expense.service;

import fu.tripsense.tripservice.exception.ValidationException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.util.*;

final class ExpenseRequestSupport {
  private ExpenseRequestSupport() {}
  record Cursor(Instant time, UUID id) {}
  static String hash(String text) {
    try { return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(text.getBytes(StandardCharsets.UTF_8))); }
    catch (java.security.NoSuchAlgorithmException impossible) { throw new IllegalStateException(impossible); }
  }
  static String cursor(Instant time, UUID id) {
    return Base64.getUrlEncoder().withoutPadding().encodeToString((time + "|" + id).getBytes(StandardCharsets.UTF_8));
  }
  static Cursor parse(String value) {
    if (value == null || value.isBlank()) return null;
    try {
      if (value.length() > 200) throw new IllegalArgumentException();
      String[] parts = new String(Base64.getUrlDecoder().decode(value), StandardCharsets.UTF_8).split("\\|", -1);
      if (parts.length != 2) throw new IllegalArgumentException();
      return new Cursor(Instant.parse(parts[0]), UUID.fromString(parts[1]));
    } catch (RuntimeException exception) { throw new ValidationException("VALIDATION_FAILED", "Invalid pagination cursor"); }
  }
}
