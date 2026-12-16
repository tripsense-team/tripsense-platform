package fu.tripsense.userservice.service.impl;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

import fu.tripsense.userservice.dto.request.ResetPasswordRequest;
import fu.tripsense.userservice.dto.request.VerifyResetOtpRequest;
import fu.tripsense.userservice.entity.PasswordResetCode;
import fu.tripsense.userservice.entity.User;
import fu.tripsense.userservice.repository.PasswordResetCodeRepository;
import fu.tripsense.userservice.repository.UserRepository;
import fu.tripsense.userservice.util.TokenHashUtils;
import java.lang.reflect.Method;
import java.time.LocalDateTime;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.transaction.annotation.Transactional;

@ExtendWith(MockitoExtension.class)
class AuthServiceResetOtpTest {

  private static final String EMAIL = "user@example.test";

  @Mock private UserRepository userRepository;
  @Mock private PasswordResetCodeRepository passwordResetCodeRepository;
  @InjectMocks private AuthServiceImpl service;

  private PasswordResetCode code;

  @BeforeEach
  void setUp() {
    User user = new User();
    code =
        PasswordResetCode.builder()
            .user(user)
            .codeHash(TokenHashUtils.hashToken("123456"))
            .expiresAt(LocalDateTime.now().plusMinutes(10))
            .attemptCount(0)
            .build();
    org.mockito.Mockito.lenient().when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(user));
    org.mockito.Mockito.lenient().when(passwordResetCodeRepository.findTopByUserIdOrderByCreatedAtDesc(user.getId()))
        .thenReturn(Optional.of(code));
  }

  private void verifyOtp(String otp) {
    service.verifyResetOtp(new VerifyResetOtpRequest(EMAIL, otp));
  }

  @Test
  void correctCodePassesWithoutBeingConsumed() {
    LocalDateTime expiry = code.getExpiresAt();
    assertDoesNotThrow(() -> verifyOtp("123456"));
    assertEquals(expiry, code.getExpiresAt());
    verify(passwordResetCodeRepository, never()).save(code);
  }

  @Test
  void wrongCodeCountsAnAttempt() {
    assertThrows(BadCredentialsException.class, () -> verifyOtp("000000"));
    assertEquals(1, code.getAttemptCount());
    verify(passwordResetCodeRepository).save(code);
  }

  @Test
  void expiredCodeIsRejected() {
    code.setExpiresAt(LocalDateTime.now().minusSeconds(1));
    assertThrows(BadCredentialsException.class, () -> verifyOtp("123456"));
  }

  @Test
  void lockedAfterFiveFailuresEvenWithTheCorrectCode() {
    code.setAttemptCount(5);
    assertThrows(BadCredentialsException.class, () -> verifyOtp("123456"));
  }

  @Test
  void failedAttemptsAreNotRolledBack() throws Exception {
    for (Method method :
        new Method[] {
          AuthServiceImpl.class.getMethod("verifyResetOtp", VerifyResetOtpRequest.class),
          AuthServiceImpl.class.getMethod("resetPassword", ResetPasswordRequest.class)
        }) {
      Class<?>[] noRollback = method.getAnnotation(Transactional.class).noRollbackFor();
      assertTrue(
          noRollback.length == 1 && noRollback[0] == BadCredentialsException.class,
          method.getName());
    }
  }
}
