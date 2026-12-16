"use client";

import * as React from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  AlertCircle,
  ArrowLeft,
  Check,
  CheckCircle2,
  Eye,
  EyeOff,
  KeyRound,
  ShieldCheck,
  Sparkles,
} from "lucide-react";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";
import { OtpInput } from "./otp-input";
import { siteConfig } from "@/config/site";
import { useAuth } from "../context/auth-context";
import { type AuthModalStep } from "../types";
import { getAuthErrorMessage } from "../utils/auth-error-helper";
import { isUserAdmin, isUserPartner } from "../utils/role-helpers";
import { GoogleLogin } from "@react-oauth/google";
import { cn } from "@/lib/utils";
import { isSafeInternalUrl } from "@/lib/url-utils";
import { ApiError } from "@/services/api-client";
import { useTranslation } from "@/i18n";
import { useForgotPassword } from "../hooks/use-forgot-password";
import { useResetPassword } from "../hooks/use-reset-password";
import { useVerifyResetOtp } from "../hooks/use-verify-reset-otp";

interface AuthModalProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  initialMode?: "signin" | "signup";
  returnUrl?: string | null;
  initialEmail?: string | null;
  initialStep?: AuthModalStep;
}

export function AuthModal({
  open,
  onOpenChange,
  initialMode = "signin",
  returnUrl,
  initialEmail,
  initialStep = "email",
}: AuthModalProps) {
  const router = useRouter();
  const { t } = useTranslation();
  const { login, loginWithGoogle, register, verifyEmail, resendCode } =
    useAuth();
  const { mutateAsync: forgotPasswordApi } = useForgotPassword();
  const { mutateAsync: resetPasswordApi } = useResetPassword();
  const { mutateAsync: verifyResetOtpApi } = useVerifyResetOtp();
  const [showNewPassword, setShowNewPassword] = React.useState(false);
  const [showLoginPassword, setShowLoginPassword] = React.useState(false);

  const [mode, setMode] = React.useState<"signin" | "signup">(initialMode);
  const [step, setStep] = React.useState<AuthModalStep>(initialStep);

  // Form states
  const [email, setEmail] = React.useState(initialEmail ?? "");
  const [password, setPassword] = React.useState("");
  const [confirmPassword, setConfirmPassword] = React.useState("");
  const [otpCode, setOtpCode] = React.useState("");

  // UI states
  const [loading, setLoading] = React.useState(false);
  const [errorMsg, setErrorMsg] = React.useState("");
  const [successMsg, setSuccessMsg] = React.useState("");
  const [timer, setTimer] = React.useState(60);
  const [googleBtnWidth, setGoogleBtnWidth] = React.useState<number | undefined>(undefined);
  const googleBtnContainerRef = React.useRef<HTMLDivElement>(null);
  const redirectTimerRef = React.useRef<ReturnType<typeof setTimeout> | null>(null);

  React.useEffect(() => {
    return () => {
      if (redirectTimerRef.current) {
        clearTimeout(redirectTimerRef.current);
        redirectTimerRef.current = null;
      }
    };
  }, []);

  React.useEffect(() => {
    if (!open || step !== "email") return;
    const updateWidth = () => {
      if (googleBtnContainerRef.current) {
        const clientWidth = googleBtnContainerRef.current.clientWidth;
        if (clientWidth > 0) {
          setGoogleBtnWidth(Math.min(400, Math.max(200, Math.floor(clientWidth))));
        }
      }
    };
    updateWidth();
    const observer = new ResizeObserver(updateWidth);
    if (googleBtnContainerRef.current) {
      observer.observe(googleBtnContainerRef.current);
    }
    return () => observer.disconnect();
  }, [open, step]);

  // Sync initialMode when modal opens
  const prevOpenRef = React.useRef(open);
  React.useEffect(() => {
    if (open && !prevOpenRef.current) {
      setMode(initialMode);
      setStep(initialStep);
      setErrorMsg("");
      setSuccessMsg("");
      setOtpCode("");
      setPassword("");
      setShowLoginPassword(false);
      setConfirmPassword("");
      setEmail(initialEmail ?? "");
    }
    prevOpenRef.current = open;
  }, [open, initialMode, initialEmail]);

  // OTP Countdown timer effect
  React.useEffect(() => {
    let interval: NodeJS.Timeout;
    if ((step === "verify-otp" || step === "verify-reset-otp") && timer > 0) {
      interval = setInterval(() => {
        setTimer((prev) => prev - 1);
      }, 1000);
    }
    return () => clearInterval(interval);
  }, [step, timer]);

  const handleContinueEmail = (e: React.FormEvent) => {
    e.preventDefault();
    if (!email.trim() || !email.includes("@")) {
      setErrorMsg(t("auth.invalidEmail"));
      return;
    }
    setErrorMsg("");
    if (mode === "signup") {
      setStep("register-details");
    } else {
      setStep("login-password");
    }
  };

  const handleGoogleSuccess = async (idToken: string) => {
    if (loading) return;
    setLoading(true);
    setErrorMsg("");
    try {
      const response = await loginWithGoogle(idToken);
      setSuccessMsg(t("auth.googleLoginSuccess"));

      const rawParam =
        returnUrl ||
        (typeof window !== "undefined"
          ? new URLSearchParams(window.location.search).get("returnUrl")
          : null);
      const safeReturn = isSafeInternalUrl(rawParam) ? rawParam : null;
      const isAdmin = isUserAdmin(response.data?.user);
      const isPartner = isUserPartner(response.data?.user);
      const destination =
        safeReturn || (isAdmin ? "/admin" : isPartner ? "/partner" : "/explore");

      if (redirectTimerRef.current) {
        clearTimeout(redirectTimerRef.current);
      }
      redirectTimerRef.current = setTimeout(() => {
        redirectTimerRef.current = null;
        onOpenChange(false);
        router.replace(destination);
      }, 800);
    } catch (err: unknown) {
      const errorText = getAuthErrorMessage(
        err,
        t("errors.googleAuthFailed"),
        t,
        "oauth",
      );
      setErrorMsg(errorText);

      // If account exists as standard account, guide them directly to password login
      if (
        errorText.includes("tài khoản thường") ||
        (err instanceof ApiError && err.status === 409)
      ) {
        setMode("signin");
        setStep("login-password");
      }
    } finally {
      setLoading(false);
    }
  };

  const handleLoginSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (loading) return;
    if (!password) {
      setErrorMsg(t("auth.passwordRequired"));
      return;
    }
    setLoading(true);
    setErrorMsg("");
    try {
      const response = await login({ email, password });
      setSuccessMsg(t("auth.loginSuccess"));

      const rawParam =
        returnUrl ||
        (typeof window !== "undefined"
          ? new URLSearchParams(window.location.search).get("returnUrl")
          : null);
      const safeReturn = isSafeInternalUrl(rawParam) ? rawParam : null;
      const isAdmin = isUserAdmin(response.data?.user);
      const isPartner = isUserPartner(response.data?.user);
      const destination =
        safeReturn || (isAdmin ? "/admin" : isPartner ? "/partner" : "/explore");

      if (redirectTimerRef.current) {
        clearTimeout(redirectTimerRef.current);
      }
      redirectTimerRef.current = setTimeout(() => {
        redirectTimerRef.current = null;
        onOpenChange(false);
        router.replace(destination);
      }, 800);
    } catch (err: unknown) {
      setErrorMsg(
        getAuthErrorMessage(err, t("errors.badCredentials"), t),
      );
    } finally {
      setLoading(false);
    }
  };

  const handleRegisterSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (loading) return;
    if (!email.trim() || !password || !confirmPassword) {
      setErrorMsg(t("auth.fillAllFields"));
      return;
    }
    if (password !== confirmPassword) {
      setErrorMsg(t("auth.passwordMismatch"));
      return;
    }
    setLoading(true);
    setErrorMsg("");
    try {
      await register({ email, password });
      setStep("verify-otp");
      setTimer(60);
      setSuccessMsg(t("auth.otpSent"));
    } catch (err: unknown) {
      setErrorMsg(
        getAuthErrorMessage(err, t("errors.emailInUse"), t),
      );
    } finally {
      setLoading(false);
    }
  };

  const handleVerifyOtpSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (loading) return;
    if (otpCode.length < 6) {
      setErrorMsg(t("auth.otpLengthError"));
      return;
    }
    setLoading(true);
    setErrorMsg("");
    try {
      await verifyEmail({ email, code: otpCode });
      setSuccessMsg(t("auth.verifySuccess"));
      setTimeout(() => {
        setMode("signin");
        setStep("login-password");
      }, 1200);
    } catch (err: unknown) {
      setErrorMsg(
        getAuthErrorMessage(err, t("errors.otpInvalid"), t),
      );
    } finally {
      setLoading(false);
    }
  };

  const handleResendCode = async () => {
    if (timer > 0) return;
    setLoading(true);
    setErrorMsg("");
    try {
      if (step === "verify-reset-otp") {
        await forgotPasswordApi({ email });
        setOtpCode("");
      } else {
        await resendCode({ email });
      }
      setTimer(60);
      setSuccessMsg(t("auth.otpResent"));
    } catch (err: unknown) {
      setErrorMsg(
        getAuthErrorMessage(err, t("auth.resendFailed"), t),
      );
    } finally {
      setLoading(false);
    }
  };

  const handleForgotPasswordSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (loading) return;
    if (!email.trim() || !email.includes("@")) {
      setErrorMsg(t("auth.invalidEmail"));
      return;
    }
    setLoading(true);
    setErrorMsg("");
    try {
      await forgotPasswordApi({ email });
      setOtpCode("");
      setPassword("");
      setConfirmPassword("");
      setShowNewPassword(false);
      setStep("verify-reset-otp");
      setTimer(60);
      setSuccessMsg(t("auth.otpSent"));
    } catch (err: unknown) {
      setErrorMsg(
        err instanceof ApiError && err.status === 401
          ? t("auth.forgotPasswordUnavailable")
          : getAuthErrorMessage(err, t("errors.generic"), t),
      );
    } finally {
      setLoading(false);
    }
  };

  const getResetErrorMessage = (err: unknown) =>

    err instanceof ApiError && err.status === 401

      ? t("errors.otpInvalid")

      : getAuthErrorMessage(err, t("errors.generic"), t);


  const handleVerifyResetOtpSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (loading) return;
    if (otpCode.length < 6) {
      setErrorMsg(t("auth.otpLengthError"));
      return;
    }

    setLoading(true);
    setErrorMsg("");
    setSuccessMsg("");
    try {
      await verifyResetOtpApi({ email, otp: otpCode });
      setStep("reset-password");
    } catch (err: unknown) {
      setOtpCode("");
      setErrorMsg(getResetErrorMessage(err));
    } finally {
      setLoading(false);
    }
  };

  const handleResetPasswordSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (loading) return;
    if (otpCode.length < 6) {
      setErrorMsg(t("auth.otpLengthError"));
      return;
    }
    if (!password || password.length < 6) {
      setErrorMsg(t("auth.newPasswordMinLength"));
      return;
    }
    if (password !== confirmPassword) {
      setErrorMsg(t("auth.passwordMismatch"));
      return;
    }

    setLoading(true);
    setErrorMsg("");
    try {
      await resetPasswordApi({ email, otp: otpCode, newPassword: password });
      setSuccessMsg(t("auth.passwordResetSuccess"));
      setTimeout(() => {
        setMode("signin");
        setStep("login-password");
      }, 1500);
    } catch (err: unknown) {
      setErrorMsg(getResetErrorMessage(err));
    } finally {
      setLoading(false);
    }
  };

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-[440px] p-6 sm:p-8 rounded-3xl border border-border bg-card shadow-2xl text-card-foreground">
        <DialogHeader className="sr-only">
          <DialogTitle>{t("auth.authentication")}</DialogTitle>
        </DialogHeader>

        {/* Back Button if in sub-step */}
        {step !== "email" && (
          <button
            type="button"
            onClick={() => {
              setErrorMsg("");
              setSuccessMsg("");
              if (step === "reset-password") {
                setStep("verify-reset-otp");
              } else if (step === "verify-reset-otp") {
                setStep("forgot-password");
              } else {
                setStep(initialStep);
              }
            }}
            className="absolute left-3 top-3 flex h-10 w-10 items-center justify-center rounded-full text-muted-foreground hover:bg-accent hover:text-foreground transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          >
            <ArrowLeft className="h-5 w-5" />
            <span className="sr-only">{t("auth.back")}</span>
          </button>
        )}

        {/* Step 1: Initial Email & Social Screen */}
        {step === "email" && (
          <div className="flex flex-col items-center text-center space-y-6 pt-2">
            <div className="text-4xl animate-bounce-subtle">👋</div>

            <div className="space-y-1">
              <h2 className="text-2xl sm:text-3xl font-bold tracking-tight text-foreground">
                {mode === "signin"
                  ? t("auth.welcomeTitle")
                  : t("auth.joinTitle", { name: siteConfig.name })}
              </h2>
              <p className="text-xs text-muted-foreground">
                {mode === "signin"
                  ? t("auth.welcomeSubtitle")
                  : t("auth.createAccountSubtitle")}
              </p>
            </div>

            {errorMsg && (
              <div
                role="alert"
                className="w-full flex items-start gap-2.5 text-xs font-medium text-destructive bg-destructive/10 border border-destructive/20 p-3 rounded-2xl text-left break-words"
              >
                <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-destructive" />
                <span className="flex-1 leading-relaxed">{errorMsg}</span>
              </div>
            )}

            {/* Email Form */}
            <form onSubmit={handleContinueEmail} className="w-full space-y-3">
              <Input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder={t("auth.email")}
                className="h-12 rounded-full px-5 text-sm border-input bg-card shadow-2xs focus-visible:ring-2 focus-visible:ring-primary"
              />
              {mode === "signin" && (
                <div className="flex justify-end px-2 text-xs">
                  <button
                    type="button"
                    onClick={() => {
                      setErrorMsg("");
                      setSuccessMsg("");
                      setStep("forgot-password");
                    }}
                    className="font-medium text-muted-foreground underline hover:text-foreground transition-colors"
                  >
                    {t("auth.forgotPassword")}
                  </button>
                </div>
              )}
              <Button
                type="submit"
                className="w-full h-12 rounded-full bg-black text-white hover:bg-black/90 font-semibold text-sm shadow-md transition-all border border-white/10"
              >
                {t("auth.continue")}
              </Button>
            </form>

            {/* Or Separator */}
            <div className="relative w-full flex items-center justify-center my-2">
              <div className="w-full border-t border-border" />
              <span className="absolute bg-card px-3 text-xs text-muted-foreground font-medium">
                {t("common.or")}
              </span>
            </div>

            {/* Social Login Buttons */}
            <div ref={googleBtnContainerRef} className="w-full flex justify-center">
              {process.env.NEXT_PUBLIC_GOOGLE_CLIENT_ID ? (
                <div className="w-full flex justify-center">
                  <GoogleLogin
                    onSuccess={(credentialResponse) => {
                      if (credentialResponse.credential) {
                        handleGoogleSuccess(credentialResponse.credential);
                      }
                    }}
                    onError={() => {
                      setErrorMsg(t("errors.googleAuthFailed"));
                    }}
                    shape="pill"
                    theme="outline"
                    // Google only shows its personalized (name + email) variant at size large.
                    size="medium"
                    text="continue_with"
                    width={googleBtnWidth ? `${googleBtnWidth}` : undefined}
                  />
                </div>
              ) : (
                <Button
                  type="button"
                  variant="outline"
                  onClick={() => {
                    if (process.env.NODE_ENV === "development") {
                      console.warn(
                        "[Auth] Google OAuth is unavailable because NEXT_PUBLIC_GOOGLE_CLIENT_ID is not configured.",
                      );
                    }
                    setErrorMsg(t("errors.googleNotConfigured"));
                  }}
                  className="w-full h-12 rounded-full border-border bg-card hover:bg-accent text-foreground text-sm font-semibold gap-3 justify-center shadow-2xs"
                >
                  <svg className="h-4 w-4" viewBox="0 0 24 24">
                    <path
                      fill="#4285F4"
                      d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"
                    />
                    <path
                      fill="#34A853"
                      d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"
                    />
                    <path
                      fill="#FBBC05"
                      d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z"
                    />
                    <path
                      fill="#EA4335"
                      d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z"
                    />
                  </svg>
                  <span>{t("auth.continueGoogle")}</span>
                </Button>
              )}
            </div>

            {/* Mode Switch Toggle */}
            <div className="text-xs text-muted-foreground">
              {mode === "signin" ? (
                <span>
                  {t("auth.noAccount")}{" "}
                  <button
                    type="button"
                    onClick={() => {
                      setMode("signup");
                      setErrorMsg("");
                    }}
                    className="font-bold text-foreground underline hover:text-primary transition-colors"
                  >
                    {t("auth.register")}
                  </button>
                </span>
              ) : (
                <span>
                  {t("auth.alreadyHaveAccount")}{" "}
                  <button
                    type="button"
                    onClick={() => {
                      setMode("signin");
                      setErrorMsg("");
                    }}
                    className="font-bold text-foreground underline hover:text-primary transition-colors"
                  >
                    {t("auth.login")}
                  </button>
                </span>
              )}
            </div>

            <p className="text-micro text-muted-foreground leading-relaxed pt-2">
              {t("auth.termsAgreementPrefix", { name: siteConfig.name })}{" "}
              <Link href="#" className="underline hover:text-foreground">
                {t("auth.termsOfService")}
              </Link>{" "}
              {t("auth.termsAgreementMiddle")}{" "}
              <Link href="#" className="underline hover:text-foreground">
                {t("auth.privacyPolicy")}
              </Link>
              .
            </p>
          </div>
        )}

        {/* Step 2: Login Password */}
        {step === "login-password" && (
          <div className="flex flex-col items-center text-center space-y-6 pt-4">
            <h3 className="text-xl font-bold text-foreground">
              {t("auth.welcomeBack")}
            </h3>
            <p className="text-xs text-muted-foreground">
              {t("auth.enterPasswordFor")}{" "}
              <span className="font-semibold text-foreground">{email}</span>
            </p>

            {errorMsg && (
              <div
                role="alert"
                className="w-full flex items-start gap-2.5 text-xs font-medium text-destructive bg-destructive/10 border border-destructive/20 p-3 rounded-2xl text-left break-words"
              >
                <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-destructive" />
                <span className="flex-1 leading-relaxed">{errorMsg}</span>
              </div>
            )}

            <form onSubmit={handleLoginSubmit} className="w-full space-y-4">
              <div className="relative">
                <Input
                  type={showLoginPassword ? "text" : "password"}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder={t("auth.password")}
                  autoComplete="current-password"
                  className="h-12 rounded-2xl pl-4 pr-12 text-sm"
                  autoFocus
                />
                <button
                  type="button"
                  onClick={() => setShowLoginPassword((v) => !v)}
                  aria-label={t(
                    showLoginPassword ? "auth.hidePassword" : "auth.showPassword",
                  )}
                  className="absolute right-1 top-1 flex h-10 w-10 items-center justify-center rounded-full text-muted-foreground hover:text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                >
                  {showLoginPassword ? (
                    <EyeOff className="h-4 w-4" />
                  ) : (
                    <Eye className="h-4 w-4" />
                  )}
                </button>
              </div>
              <Button
                type="submit"
                disabled={loading}
                loading={loading}
                loadingText={t("auth.loggingIn")}
                className="w-full h-12 rounded-full font-semibold text-sm shadow-md"
              >
                {t("auth.login")}
              </Button>
            </form>
            <div className="text-xs pt-1">
              <button
                type="button"
                onClick={() => {
                  setErrorMsg("");
                  setSuccessMsg("");
                  setStep("forgot-password");
                }}
                className="font-medium text-muted-foreground hover:text-foreground underline transition-colors"
              >
                {t("auth.forgotPassword")}
              </button>
            </div>
          </div>
        )}

        {/* Step 2: Register Details (with Password Confirmation) */}
        {step === "register-details" && (
          <div className="flex flex-col items-center text-center space-y-6 pt-4">
            <h3 className="text-xl font-bold text-foreground">
              {t("auth.createAccount")}
            </h3>
            <p className="text-xs text-muted-foreground">
              {t("auth.registeringWith")}{" "}
              <span className="font-semibold text-foreground">{email}</span>
            </p>

            {errorMsg && (
              <div
                role="alert"
                className="w-full flex items-start gap-2.5 text-xs font-medium text-destructive bg-destructive/10 border border-destructive/20 p-3 rounded-2xl text-left break-words"
              >
                <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-destructive" />
                <span className="flex-1 leading-relaxed">{errorMsg}</span>
              </div>
            )}

            <form onSubmit={handleRegisterSubmit} className="w-full space-y-3">
              <Input
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder={t("auth.createPasswordPlaceholder")}
                className="h-12 rounded-2xl px-4 text-sm"
                autoFocus
              />
              <Input
                type="password"
                value={confirmPassword}
                onChange={(e) => setConfirmPassword(e.target.value)}
                placeholder={t("auth.confirmPassword")}
                className="h-12 rounded-2xl px-4 text-sm"
              />
              <Button
                type="submit"
                disabled={loading}
                loading={loading}
                loadingText={t("auth.registering")}
                className="w-full h-12 rounded-full font-semibold text-sm shadow-md gap-2"
              >
                <span>{t("auth.continueToVerify")}</span>
                <Sparkles className="h-4 w-4 text-amber-200" />
              </Button>
            </form>
          </div>
        )}

        {/* Step 3: Verify Gmail OTP */}
        {step === "verify-otp" && (
          <div className="flex flex-col items-center text-center space-y-6 pt-4">
            <div className="p-3 rounded-full bg-primary/10 text-primary">
              <CheckCircle2 className="h-8 w-8" />
            </div>

            <div className="space-y-1">
              <h3 className="text-xl font-bold text-foreground">
                {t("auth.checkEmail")}
              </h3>
              <p className="text-xs text-muted-foreground max-w-xs">
                {t("auth.verificationCodeSent", { email })}
              </p>
            </div>

            {errorMsg && (
              <div
                role="alert"
                className="w-full flex items-start gap-2.5 text-xs font-medium text-destructive bg-destructive/10 border border-destructive/20 p-3 rounded-2xl text-left break-words"
              >
                <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-destructive" />
                <span className="flex-1 leading-relaxed">{errorMsg}</span>
              </div>
            )}

            {successMsg && (
              <div className="w-full text-xs font-medium text-green-600 bg-green-500/10 border border-green-500/20 p-2.5 rounded-xl">
                {successMsg}
              </div>
            )}

            <form onSubmit={handleVerifyOtpSubmit} className="w-full space-y-6">
              <OtpInput
                value={otpCode}
                onChange={setOtpCode}
                disabled={loading}
              />

              <Button
                type="submit"
                disabled={loading || otpCode.length < 6}
                loading={loading}
                loadingText={t("auth.verifying")}
                className="w-full h-12 rounded-full font-semibold text-sm shadow-md"
              >
                {t("auth.verifyOtp")}
              </Button>
            </form>

            <div className="text-xs text-muted-foreground pt-2">
              {t("auth.didntReceiveCode")}{" "}
              <button
                type="button"
                onClick={handleResendCode}
                disabled={timer > 0 || loading}
                className={cn(
                  "font-bold text-foreground underline hover:text-primary transition-colors",
                  timer > 0 && "opacity-50 cursor-not-allowed",
                )}
              >
                {timer > 0
                  ? t("auth.resendInSeconds", { seconds: timer })
                  : t("auth.resendCode")}
              </button>
            </div>
          </div>
        )}

        {/* Step 4: Forgot Password */}
        {step === "forgot-password" && (
          <div className="flex flex-col items-center text-center space-y-6 pt-4">
            <h3 className="text-xl font-bold text-foreground">
              {t("auth.recoverPasswordTitle")}
            </h3>
            <p className="text-xs text-muted-foreground">
              {t("auth.enterEmailToRecover")}
            </p>

            {errorMsg && (
              <div
                role="alert"
                className="w-full flex items-start gap-2.5 text-xs font-medium text-destructive bg-destructive/10 border border-destructive/20 p-3 rounded-2xl text-left break-words"
              >
                <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-destructive" />
                <span className="flex-1 leading-relaxed">{errorMsg}</span>
              </div>
            )}

            <form onSubmit={handleForgotPasswordSubmit} className="w-full space-y-4">
              <Input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder={t("auth.email")}
                className="h-12 rounded-2xl px-4 text-sm"
                required
                autoFocus
              />
              <Button
                type="submit"
                disabled={loading || !email}
                loading={loading}
                loadingText={t("common.sending")}
                className="w-full h-12 rounded-full font-semibold text-sm shadow-md"
              >
                {t("auth.sendOtp")}
              </Button>
            </form>
          </div>
        )}

        {/* Step 5: Verify the reset code before asking for a new password */}
        {step === "verify-reset-otp" && (
          <div className="flex flex-col items-center text-center space-y-6 pt-4">
            <div className="p-3 rounded-full bg-primary/10 text-primary">
              <ShieldCheck className="h-8 w-8" aria-hidden />
            </div>

            <div className="space-y-1.5">
              <p className="text-xs font-medium text-muted-foreground">
                {t("auth.resetStep", { current: 1, total: 2 })}
              </p>
              <h3 className="text-xl font-bold text-foreground">
                {t("auth.enterVerificationCode")}
              </h3>
              <p className="text-xs text-muted-foreground text-pretty">
                {t("auth.resetCodeSentTo")}{" "}
                <span className="font-semibold text-foreground break-all">
                  {email}
                </span>
              </p>
            </div>

            {errorMsg && (
              <div
                role="alert"
                className="w-full flex items-start gap-2.5 text-xs font-medium text-destructive bg-destructive/10 border border-destructive/20 p-3 rounded-2xl text-left break-words"
              >
                <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-destructive" />
                <span className="flex-1 leading-relaxed">{errorMsg}</span>
              </div>
            )}

            <form
              onSubmit={handleVerifyResetOtpSubmit}
              className="w-full space-y-6"
            >
              <OtpInput
                value={otpCode}
                onChange={setOtpCode}
                disabled={loading}
              />
              <Button
                type="submit"
                disabled={loading || otpCode.length < 6}
                loading={loading}
                loadingText={t("auth.verifying")}
                className="w-full h-12 rounded-full font-semibold text-sm shadow-md"
              >
                {t("auth.verifyOtp")}
              </Button>
            </form>

            <div className="text-xs text-muted-foreground">
              {t("auth.didntReceiveCode")}{" "}
              <button
                type="button"
                onClick={handleResendCode}
                disabled={timer > 0 || loading}
                className={cn(
                  "font-bold text-foreground underline hover:text-primary transition-colors",
                  timer > 0 && "opacity-50 cursor-not-allowed",
                )}
              >
                {timer > 0
                  ? t("auth.resendInSeconds", { seconds: timer })
                  : t("auth.resendCode")}
              </button>
            </div>
          </div>
        )}

        {/* Step 6: New password, reachable only after the code is verified */}
        {step === "reset-password" && (
          <div className="flex flex-col items-center text-center space-y-6 pt-4">
            <div className="p-3 rounded-full bg-primary/10 text-primary">
              <KeyRound className="h-8 w-8" aria-hidden />
            </div>

            <div className="space-y-1.5">
              <p className="text-xs font-medium text-muted-foreground">
                {t("auth.resetStep", { current: 2, total: 2 })}
              </p>
              <h3 className="text-xl font-bold text-foreground">
                {t("auth.createNewPasswordTitle")}
              </h3>
              <p className="text-xs text-muted-foreground text-pretty">
                {t("auth.createNewPasswordSubtitle")}
              </p>
            </div>

            {errorMsg && (
              <div
                role="alert"
                className="w-full flex items-start gap-2.5 text-xs font-medium text-destructive bg-destructive/10 border border-destructive/20 p-3 rounded-2xl text-left break-words"
              >
                <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-destructive" />
                <span className="flex-1 leading-relaxed">{errorMsg}</span>
              </div>
            )}

            {successMsg && (
              <div
                role="status"
                className="w-full text-xs font-medium text-green-600 bg-green-500/10 border border-green-500/20 p-2.5 rounded-xl"
              >
                {successMsg}
              </div>
            )}

            <form onSubmit={handleResetPasswordSubmit} className="w-full space-y-4">
              <div className="space-y-3">
                <div className="relative">
                  <Input
                    type={showNewPassword ? "text" : "password"}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder={t("auth.newPasswordPlaceholder")}
                    aria-label={t("auth.newPasswordPlaceholder")}
                    autoComplete="new-password"
                    className="h-12 rounded-2xl pl-4 pr-12 text-sm"
                    disabled={loading}
                    autoFocus
                  />
                  <button
                    type="button"
                    onClick={() => setShowNewPassword((v) => !v)}
                    aria-label={t(
                      showNewPassword ? "auth.hidePassword" : "auth.showPassword",
                    )}
                    className="absolute right-1 top-1 flex h-10 w-10 items-center justify-center rounded-full text-muted-foreground hover:text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                  >
                    {showNewPassword ? (
                      <EyeOff className="h-4 w-4" />
                    ) : (
                      <Eye className="h-4 w-4" />
                    )}
                  </button>
                </div>
                <Input
                  type={showNewPassword ? "text" : "password"}
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                  placeholder={t("auth.confirmNewPasswordPlaceholder")}
                  aria-label={t("auth.confirmNewPasswordPlaceholder")}
                  autoComplete="new-password"
                  className="h-12 rounded-2xl px-4 text-sm"
                  disabled={loading}
                />
              </div>

              <ul className="space-y-1.5 px-1 text-left text-xs">
                {[
                  { key: "auth.passwordRuleLength", ok: password.length >= 6 },
                  {
                    key: "auth.passwordRuleMatch",
                    ok: password.length > 0 && password === confirmPassword,
                  },
                ].map((rule) => (
                  <li
                    key={rule.key}
                    className={cn(
                      "flex items-center gap-2 transition-colors",
                      rule.ok ? "text-green-600" : "text-muted-foreground",
                    )}
                  >
                    <span
                      aria-hidden
                      className={cn(
                        "flex h-4 w-4 items-center justify-center rounded-full border",
                        rule.ok
                          ? "border-green-600 bg-green-600 text-white"
                          : "border-border",
                      )}
                    >
                      {rule.ok && <Check className="h-3 w-3" />}
                    </span>
                    {t(rule.key)}
                  </li>
                ))}
              </ul>

              <Button
                type="submit"
                disabled={
                  loading || password.length < 6 || password !== confirmPassword
                }
                loading={loading}
                loadingText={t("common.processing")}
                className="w-full h-12 rounded-full font-semibold text-sm shadow-md"
              >
                {t("auth.resetPasswordTitle")}
              </Button>
            </form>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}

