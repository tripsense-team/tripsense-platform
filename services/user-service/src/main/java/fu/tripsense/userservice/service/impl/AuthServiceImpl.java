package fu.tripsense.userservice.service.impl;

import com.google.api.client.googleapis.auth.oauth2.GoogleIdToken;
import fu.tripsense.userservice.dto.request.AppleLoginRequest;
import fu.tripsense.userservice.dto.request.ChangePasswordRequest;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import fu.tripsense.userservice.dto.request.ForgotPasswordRequest;
import fu.tripsense.userservice.dto.request.GoogleLoginRequest;
import fu.tripsense.userservice.dto.request.LoginRequest;
import fu.tripsense.userservice.dto.request.RegisterRequest;
import fu.tripsense.userservice.dto.request.ResetPasswordRequest;
import fu.tripsense.userservice.dto.request.VerifyResetOtpRequest;
import fu.tripsense.userservice.dto.response.LoginResponse;
import fu.tripsense.userservice.dto.response.LoginResult;
import fu.tripsense.userservice.dto.response.RefreshResponse;
import fu.tripsense.userservice.dto.response.RefreshResult;
import fu.tripsense.userservice.dto.response.UserDto;
import fu.tripsense.userservice.entity.PasswordResetCode;
import fu.tripsense.userservice.entity.RefreshToken;
import fu.tripsense.userservice.entity.Session;
import fu.tripsense.userservice.entity.User;
import fu.tripsense.userservice.entity.UserProfile;
import fu.tripsense.userservice.enums.UserStatus;
import fu.tripsense.userservice.exception.OAuthAccountConflictException;
import fu.tripsense.userservice.repository.PasswordResetCodeRepository;
import fu.tripsense.userservice.repository.RefreshTokenRepository;
import fu.tripsense.userservice.repository.SessionRepository;
import fu.tripsense.userservice.repository.UserProfileRepository;
import fu.tripsense.userservice.repository.UserRepository;
import fu.tripsense.userservice.client.EmailClient;
import fu.tripsense.userservice.service.AppleTokenVerifier;
import fu.tripsense.userservice.service.AuthService;
import fu.tripsense.userservice.service.GoogleTokenVerifier;
import fu.tripsense.userservice.service.VerificationService;
import fu.tripsense.userservice.util.CookieUtils;
import fu.tripsense.userservice.util.JwtUtils;
import fu.tripsense.userservice.util.TokenHashUtils;
import fu.tripsense.userservice.validator.EmailVerificationValidator;
import fu.tripsense.userservice.validator.RefreshTokenValidator;
import fu.tripsense.userservice.validator.SessionValidator;
import fu.tripsense.userservice.validator.UserValidator;
import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.security.SecureRandom;
import java.util.Date;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseCookie;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.InsufficientAuthenticationException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Slf4j
public class AuthServiceImpl implements AuthService {

  private final UserRepository userRepository;
  private final UserProfileRepository userProfileRepository;
  private final SessionRepository sessionRepository;
  private final RefreshTokenRepository refreshTokenRepository;
  private final PasswordResetCodeRepository passwordResetCodeRepository;
  private final EmailClient emailClient;
  private final AuthenticationManager authenticationManager;
  private final PasswordEncoder passwordEncoder;
  private final JwtUtils jwtUtils;
  private final CookieUtils cookieUtils;
  private final VerificationService verificationService;
  private final GoogleTokenVerifier googleTokenVerifier;
  private final AppleTokenVerifier appleTokenVerifier;
  private final RefreshTokenValidator refreshTokenValidator;
  private final SessionValidator sessionValidator;
  private final UserValidator userValidator;
  private final EmailVerificationValidator emailVerificationValidator;

  @org.springframework.beans.factory.annotation.Autowired(required = false)
  private fu.tripsense.userservice.repository.AuthVerificationCodeRepository authVerificationCodeRepository;

  @Value("${jwt.idle-timeout-days}")
  private int idleTimeoutDays;

  @Value("${jwt.absolute-timeout-days}")
  private int absoluteTimeoutDays;

  @Override
  @Transactional
  public LoginResult login(LoginRequest request) {
    log.info("Processing login request for email: {}", request.email());

    Authentication authentication =
        authenticationManager.authenticate(
            new UsernamePasswordAuthenticationToken(request.email(), request.password()));

    User user = (User) authentication.getPrincipal();
    return buildLoginResult(user);
  }

  @Override
  @Transactional
  public LoginResult loginWithGoogle(GoogleLoginRequest request) {
    log.info("Processing Google OAuth login request");

    GoogleIdToken.Payload payload = googleTokenVerifier.verify(request.idToken());

    String email = payload.getEmail();
    if (email == null || email.isBlank()) {
      throw new BadCredentialsException("Google ID token does not contain a valid email");
    }

    String googleSub = payload.getSubject();
    String pictureUrl = (String) payload.get("picture");
    String googleDisplayName = normalizeOptionalDisplayName(payload.get("name"));

    // 1. Check if user already exists by email
    Optional<User> userByEmailOpt = userRepository.findByEmail(email);
    User user;
    String resolvedDisplayName;

    if (userByEmailOpt.isPresent()) {
      User existingUser = userByEmailOpt.get();

      // Check if existing account was created via Google OAuth with this exact sub
      boolean isGoogleAccount =
          "GOOGLE".equalsIgnoreCase(existingUser.getAuthProvider())
              && googleSub.equals(existingUser.getProviderId());

      if (!isGoogleAccount) {
        log.info(
            "Google OAuth login rejected: Account [{}] already exists as a standard account. Prompting standard login.",
            email);
        throw new OAuthAccountConflictException(
            "Tài khoản đã tồn tại trong hệ thống. Vui lòng đăng nhập bằng tài khoản thường.");
      }

      user = existingUser;
      log.info("Existing user authenticated via Google OAuth: {}", user.getId());

      if (user.getStatus() == UserStatus.INACTIVE) {
        throw new BadCredentialsException("Account has been deactivated");
      }

      resolvedDisplayName = syncGoogleProfileIfEmpty(user.getId(), pictureUrl, googleDisplayName);
    } else {
      // 2. Register new user from Google OAuth
      log.info("Creating new user from Google OAuth: {}", email);
      user =
          User.builder()
              .email(email)
              .password(null)
              .role("ROLE_USER")
              .status(UserStatus.ACTIVE)
              .authProvider("GOOGLE")
              .providerId(googleSub)
              .build();
      user = userRepository.save(user);

      UserProfile profile =
          UserProfile.builder()
              .userId(user.getId())
              .displayName(googleDisplayName)
              .avatarUrl(pictureUrl)
              .onboardingRequired(true)
              .build();
      userProfileRepository.save(profile);
      resolvedDisplayName = googleDisplayName;
    }

    return buildLoginResult(user, resolvedDisplayName);
  }

  @Override
  @Transactional
  public LoginResult loginWithApple(AppleLoginRequest request) {
    log.info("Processing Apple sign-in request");

    AppleTokenVerifier.AppleIdentity identity =
        appleTokenVerifier.verify(request.identityToken(), request.nonce());
    String appleName =
        normalizeOptionalDisplayName(
            ((request.givenName() == null ? "" : request.givenName())
                    + " "
                    + (request.familyName() == null ? "" : request.familyName()))
                .trim());

    // 1. A returning Apple user is found by the stable subject, never by the
    // (possibly hidden or changed) email.
    Optional<User> byApple =
        userRepository.findByAuthProviderAndProviderId("APPLE", identity.subject());
    if (byApple.isPresent()) {
      User user = byApple.get();
      if (user.getStatus() == UserStatus.INACTIVE) {
        throw new BadCredentialsException("Account has been deactivated");
      }
      String displayName = syncGoogleProfileIfEmpty(user.getId(), null, appleName);
      return buildLoginResult(user, displayName);
    }

    // 2. First time: only a verified email may create or claim an account.
    String email = identity.email();
    if (email == null || email.isBlank() || !identity.emailVerified()) {
      throw new BadCredentialsException("Apple identity token does not contain a verified email");
    }
    if (userRepository.findByEmail(email).isPresent()) {
      log.info("Apple sign-in rejected: an account with this email already exists");
      throw new OAuthAccountConflictException(
          "Tài khoản đã tồn tại trong hệ thống. Vui lòng đăng nhập bằng tài khoản thường.");
    }

    log.info("Creating new user from Apple sign-in");
    User user =
        userRepository.save(
            User.builder()
                .email(email)
                .password(null)
                .role("ROLE_USER")
                .status(UserStatus.ACTIVE)
                .authProvider("APPLE")
                .providerId(identity.subject())
                .build());
    userProfileRepository.save(
        UserProfile.builder()
            .userId(user.getId())
            .displayName(appleName)
            .onboardingRequired(true)
            .build());
    return buildLoginResult(user, appleName);
  }

  @Override
  @Transactional
  public UserDto register(RegisterRequest request) {
    log.info("Processing registration request for email: {}", request.email());

    Optional<User> existingUserOpt = userRepository.findByEmail(request.email());
    emailVerificationValidator.validateRegistrationEmail(existingUserOpt, request.email());

    User user;
    if (existingUserOpt.isPresent()) {
      User existingUser = existingUserOpt.get();
      existingUser.setPassword(passwordEncoder.encode(request.password()));
      user = userRepository.save(existingUser);
    } else {
      user =
          User.builder()
              .email(request.email())
              .password(passwordEncoder.encode(request.password()))
              .role("ROLE_USER")
              .status(UserStatus.UNVERIFIED)
              .authProvider("LOCAL")
              .build();
      user = userRepository.save(user);
      userProfileRepository.save(
          UserProfile.builder().userId(user.getId()).onboardingRequired(true).build());
    }

    verificationService.createAndSendVerificationCode(user);

    return UserDto.builder()
        .id(user.getId())
        .email(user.getEmail())
        .role(user.getRole())
        .roles(user.getRoles())
        .partnerEnrolled(user.isPartnerEnrolled())
        .status(user.getStatus())
        .hasPassword(user.getPassword() != null)
        .build();
  }

  @Override
  @Transactional
  public RefreshResult refreshToken(String rawRefreshToken) {
    log.info("Processing refresh token request with token rotation and revocation");
    LocalDateTime now = LocalDateTime.now();

    // 1. Validate old refresh token, session, and user
    RefreshToken oldToken = refreshTokenValidator.validate(rawRefreshToken, now);
    Session session = sessionValidator.validate(oldToken.getSession(), now);
    User user = userValidator.validate(session.getUser());

    // 2. Revoke old refresh token
    oldToken.setRevokedAt(now);
    refreshTokenRepository.save(oldToken);

    // 3. Extend session idle timeout
    LocalDateTime idleExpiresAt = now.plusDays(idleTimeoutDays);
    session.setLastActivityAt(now);
    session.setIdleExpiresAt(idleExpiresAt);
    sessionRepository.save(session);

    // 4. Create and save new RefreshToken entity linked to oldToken
    RefreshToken newToken =
        RefreshToken.builder()
            .session(session)
            .replacedToken(oldToken)
            .tokenHash("PENDING_" + UUID.randomUUID())
            .expiresAt(idleExpiresAt)
            .build();
    newToken = refreshTokenRepository.save(newToken);

    // 5. Generate signed JWT Refresh Token with type=REFRESH and jti = newToken.getId()
    Date expiryDate = Date.from(idleExpiresAt.atZone(ZoneId.systemDefault()).toInstant());
    String newRefreshToken = jwtUtils.generateRefreshToken(user, newToken.getId(), expiryDate);
    String newTokenHash = TokenHashUtils.hashToken(newRefreshToken);

    newToken.setTokenHash(newTokenHash);
    refreshTokenRepository.save(newToken);

    // 6. Generate new Access Token
    String newAccessToken = jwtUtils.generateAccessToken(user);

    // 7. Create new HttpOnly Refresh Token Cookie
    long maxAgeSeconds = Duration.between(now, idleExpiresAt).getSeconds();
    ResponseCookie cookie = cookieUtils.createRefreshTokenCookie(newRefreshToken, maxAgeSeconds);

    log.info("Access token and refresh token rotated successfully for user id: {}", user.getId());

    RefreshResponse response = RefreshResponse.builder().accessToken(newAccessToken).build();

    return new RefreshResult(response, cookie);
  }

  @Override
  @Transactional
  public ResponseCookie logout(String rawRefreshToken) {
    log.info("Processing logout for current device");
    LocalDateTime now = LocalDateTime.now();

    if (rawRefreshToken != null && !rawRefreshToken.isBlank()) {
      try {
        String tokenHash = TokenHashUtils.hashToken(rawRefreshToken);
        Optional<RefreshToken> tokenOpt = refreshTokenRepository.findByTokenHash(tokenHash);
        if (tokenOpt.isPresent()) {
          RefreshToken token = tokenOpt.get();
          token.setRevokedAt(now);
          refreshTokenRepository.save(token);

          if (token.getSession() != null) {
            Session session = token.getSession();
            session.setRevokedAt(now);
            sessionRepository.save(session);
          }
        }
      } catch (Exception e) {
        log.warn(
            "Failed to invalidate refresh token during single device logout: {}", e.getMessage());
      }
    }

    return cookieUtils.cleanRefreshTokenCookie();
  }

  @Override
  @Transactional
  public ResponseCookie logoutAll(String rawRefreshToken, User currentUser) {
    log.info(
        "Processing multi-device logout for user: {}",
        currentUser != null ? currentUser.getId() : "via-cookie");
    LocalDateTime now = LocalDateTime.now();

    UUID targetUserId = null;
    if (currentUser != null) {
      targetUserId = currentUser.getId();
    } else if (rawRefreshToken != null && !rawRefreshToken.isBlank()) {
      try {
        String tokenHash = TokenHashUtils.hashToken(rawRefreshToken);
        Optional<RefreshToken> tokenOpt = refreshTokenRepository.findByTokenHash(tokenHash);
        if (tokenOpt.isPresent() && tokenOpt.get().getSession() != null) {
          targetUserId = tokenOpt.get().getSession().getUser().getId();
        }
      } catch (Exception e) {
        log.warn(
            "Could not extract user id from refresh token during logoutAll: {}", e.getMessage());
      }
    }

    if (targetUserId == null) {
      throw new InsufficientAuthenticationException(
          "Authentication required to logout of all devices");
    }

    // Bulk revoke all active sessions & refresh tokens for this user in 2 direct DB queries
    int revokedSessions = sessionRepository.revokeAllByUserId(targetUserId, now);
    int revokedTokens = refreshTokenRepository.revokeAllByUserId(targetUserId, now);

    log.info(
        "Bulk revoked {} active sessions and {} refresh tokens for user id: {}",
        revokedSessions,
        revokedTokens,
        targetUserId);

    return cookieUtils.cleanRefreshTokenCookie();
  }

  private LoginResult buildLoginResult(User user) {
    String displayName =
        userProfileRepository
            .findById(user.getId())
            .map(UserProfile::getDisplayName)
            .filter(name -> name != null && !name.isBlank())
            .orElse(null);
    return buildLoginResult(user, displayName);
  }

  private LoginResult buildLoginResult(User user, String displayName) {
    LocalDateTime now = LocalDateTime.now();
    LocalDateTime idleExpiresAt = now.plusDays(idleTimeoutDays);
    LocalDateTime absoluteExpiresAt = now.plusDays(absoluteTimeoutDays);

    // 1. Create and save Session
    Session session =
        Session.builder()
            .user(user)
            .lastActivityAt(now)
            .idleExpiresAt(idleExpiresAt)
            .absoluteExpiresAt(absoluteExpiresAt)
            .build();
    session = sessionRepository.save(session);

    // 2. Save RefreshToken entity to let JPA generate UUID id
    RefreshToken refreshToken =
        RefreshToken.builder()
            .session(session)
            .tokenHash("PENDING_" + UUID.randomUUID())
            .expiresAt(idleExpiresAt)
            .build();
    refreshToken = refreshTokenRepository.save(refreshToken);

    // 3. Generate signed JWT Refresh Token with type=REFRESH and jti = refreshToken.getId()
    Date expiryDate = Date.from(idleExpiresAt.atZone(ZoneId.systemDefault()).toInstant());
    String rawRefreshToken = jwtUtils.generateRefreshToken(user, refreshToken.getId(), expiryDate);
    String tokenHash = TokenHashUtils.hashToken(rawRefreshToken);

    refreshToken.setTokenHash(tokenHash);
    refreshTokenRepository.save(refreshToken);

    // 4. Generate stateless JWT Access Token with type=ACCESS
    String accessToken = jwtUtils.generateAccessToken(user);

    // 5. Create HttpOnly Refresh Token Cookie
    long maxAgeSeconds = Duration.between(now, idleExpiresAt).getSeconds();
    ResponseCookie cookie = cookieUtils.createRefreshTokenCookie(rawRefreshToken, maxAgeSeconds);

    // 6. Build DTO Response
    LoginResponse response =
        LoginResponse.builder()
            .accessToken(accessToken)
            .tokenType("Bearer")
            .expiresIn(jwtUtils.getAccessTokenExpirationSeconds())
            .user(
                UserDto.builder()
                    .id(user.getId())
                    .email(user.getEmail())
                    .name(displayName)
                    .role(user.getRole())
                    .roles(user.getRoles())
                    .partnerEnrolled(user.isPartnerEnrolled())
                    .status(user.getStatus())
                    .hasPassword(user.getPassword() != null)
                    .build())
            .build();

    log.info("Login tokens issued successfully for user id: {}", user.getId());
    return new LoginResult(response, cookie);
  }

  private String syncGoogleProfileIfEmpty(
      UUID userId, String pictureUrl, String googleDisplayName) {
    boolean hasPicture = pictureUrl != null && !pictureUrl.isBlank();
    boolean hasName = googleDisplayName != null && !googleDisplayName.isBlank();

    Optional<UserProfile> profileOpt = userProfileRepository.findById(userId);
    if (profileOpt.isPresent()) {
      UserProfile profile = profileOpt.get();
      boolean changed = false;
      if (hasPicture
          && (profile.getAvatarUrl() == null || profile.getAvatarUrl().isBlank())) {
        profile.setAvatarUrl(pictureUrl);
        changed = true;
      }
      if (hasName
          && (profile.getDisplayName() == null || profile.getDisplayName().isBlank())) {
        profile.setDisplayName(googleDisplayName);
        changed = true;
      }
      if (changed) {
        userProfileRepository.save(profile);
      }
      return profile.getDisplayName() != null && !profile.getDisplayName().isBlank()
          ? profile.getDisplayName()
          : null;
    }

    if (hasPicture || hasName) {
      UserProfile profile =
          UserProfile.builder()
              .userId(userId)
              .avatarUrl(hasPicture ? pictureUrl : null)
              .displayName(hasName ? googleDisplayName : null)
              .build();
      userProfileRepository.save(profile);
      return hasName ? googleDisplayName : null;
    }
    return null;
  }

  private static String normalizeOptionalDisplayName(Object rawName) {
    if (!(rawName instanceof String s)) {
      return null;
    }
    String normalized = s.trim().replaceAll("\\s+", " ");
    if (normalized.isEmpty()) {
      return null;
    }
    return normalized.length() > 80 ? normalized.substring(0, 80).trim() : normalized;
  }

  @Override
  @Transactional
  public void changePassword(ChangePasswordRequest request, User currentUser) {
    log.info("Processing change password request for user id: {}", currentUser.getId());

    // Verify current password
    if (currentUser.getPassword() == null) {
      throw new BadCredentialsException("ERR_NO_PASSWORD_SET");
    }

    if (!passwordEncoder.matches(request.currentPassword(), currentUser.getPassword())) {
      throw new BadCredentialsException("ERR_INVALID_PASSWORD");
    }

    // Update to new password
    currentUser.setPassword(passwordEncoder.encode(request.newPassword()));
    userRepository.save(currentUser);

    log.info("Password changed successfully for user id: {}", currentUser.getId());
  }

  @Override
  @Transactional
  public void forgotPassword(ForgotPasswordRequest request) {
    log.info("Processing forgot password request for email: {}", request.email());
    
    // Validate if user exists to provide feedback to UI
    User user =
        userRepository
            .findByEmail(request.email())
            .orElseThrow(
                () -> new BadCredentialsException("Email chưa được đăng ký trong hệ thống"));
    
    if (user.getPassword() == null) {
      throw new BadCredentialsException("Tài khoản này được đăng ký qua Google, vui lòng đăng nhập bằng Google");
    }

    LocalDateTime now = LocalDateTime.now();
    passwordResetCodeRepository
        .findTopByUserIdOrderByCreatedAtDesc(user.getId())
        .ifPresent(
            existingCode -> {
              if (existingCode.getExpiresAt().isAfter(now)) {
                existingCode.setExpiresAt(now);
                passwordResetCodeRepository.save(existingCode);
              }
            });

    String rawCode = String.format("%06d", new SecureRandom().nextInt(1000000));
    String codeHash = TokenHashUtils.hashToken(rawCode);

    PasswordResetCode resetCode =
        PasswordResetCode.builder()
            .user(user)
            .codeHash(codeHash)
            .expiresAt(now.plusMinutes(10))
            .attemptCount(0)
            .build();

    passwordResetCodeRepository.save(resetCode);

    if (authVerificationCodeRepository != null) {
      authVerificationCodeRepository.save(
          fu.tripsense.userservice.entity.AuthVerificationCode.builder()
              .user(user)
              .purpose("PASSWORD_RESET")
              .codeHash(codeHash)
              .expiresAt(now.plusMinutes(10))
              .attemptCount(0)
              .build());
    }

    emailClient.sendPasswordResetCode(user.getEmail(), rawCode);
  }

  // noRollbackFor: a wrong code throws, and the incremented attempt counter must still commit.
  @Override
  @Transactional(noRollbackFor = BadCredentialsException.class)
  public void verifyResetOtp(VerifyResetOtpRequest request) {
    User user =
        userRepository
            .findByEmail(request.email())
            .orElseThrow(() -> new BadCredentialsException("Invalid email or OTP code"));
    requireValidResetCode(user, request.otp(), LocalDateTime.now());
  }

  private PasswordResetCode requireValidResetCode(User user, String otp, LocalDateTime now) {
    PasswordResetCode resetCode =
        passwordResetCodeRepository
            .findTopByUserIdOrderByCreatedAtDesc(user.getId())
            .orElseThrow(() -> new BadCredentialsException("Invalid email or OTP code"));

    if (resetCode.getExpiresAt().isBefore(now)) {
      throw new BadCredentialsException("OTP code has expired");
    }

    if (resetCode.getAttemptCount() >= 5) {
      throw new BadCredentialsException("Too many failed attempts. Please request a new OTP.");
    }

    if (!resetCode.getCodeHash().equals(TokenHashUtils.hashToken(otp))) {
      resetCode.setAttemptCount(resetCode.getAttemptCount() + 1);
      passwordResetCodeRepository.save(resetCode);
      throw new BadCredentialsException("Invalid OTP code");
    }

    return resetCode;
  }

  @Override
  @Transactional(noRollbackFor = BadCredentialsException.class)
  public void resetPassword(ResetPasswordRequest request) {
    log.info("Processing reset password request for email: {}", request.email());

    User user =
        userRepository
            .findByEmail(request.email())
            .orElseThrow(() -> new BadCredentialsException("Invalid email or OTP code"));

    LocalDateTime now = LocalDateTime.now();
    PasswordResetCode resetCode = requireValidResetCode(user, request.otp(), now);

    // OTP matched! Mark as expired
    resetCode.setExpiresAt(now);
    passwordResetCodeRepository.save(resetCode);

    if (authVerificationCodeRepository != null) {
      authVerificationCodeRepository
          .findTopByUserIdAndPurposeOrderByCreatedAtDesc(user.getId(), "PASSWORD_RESET")
          .ifPresent(c -> {
            c.setConsumedAt(now);
            c.setExpiresAt(now);
            authVerificationCodeRepository.save(c);
          });
    }

    // Update password
    user.setPassword(passwordEncoder.encode(request.newPassword()));
    userRepository.save(user);

    // Revoke ALL sessions for this user to force re-login everywhere
    sessionRepository.revokeAllByUserId(user.getId(), now);

    log.info("Password reset successfully for user id: {}", user.getId());
  }
}
