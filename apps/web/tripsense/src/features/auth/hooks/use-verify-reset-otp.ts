import { useMutation } from "@tanstack/react-query";
import { authApi } from "../services/auth-api";
import { VerifyResetOtpRequest } from "../types";

export function useVerifyResetOtp() {
  return useMutation({
    mutationFn: (data: VerifyResetOtpRequest) => authApi.verifyResetOtp(data),
  });
}
