"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Loader2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { useT } from "@/components/hotel/locale-provider";
import { GoogleMark } from "@/components/auth/google-mark";
import type { Dictionary } from "@/lib/dictionaries";
import {
  beginSessionExchange,
  endSessionExchange,
  FIREBASE_SYNC_FAILURE_KEY,
  firebaseIdToken,
  signInWithGoogle,
  signOutOfFirebase,
} from "@/lib/firebase/client";

/** API error codes → translated copy. Unknown codes fall back to `generic`. */
const SERVER_ERROR_KEYS: Record<string, keyof Dictionary> = {
  invalid_token: "auth.google.error.invalid_token",
  email_missing: "auth.google.error.email_unverified",
  email_unverified: "auth.google.error.email_unverified",
  provider_not_allowed: "auth.google.error.provider_not_allowed",
  account_disabled: "auth.google.error.account_disabled",
  signup_disabled: "auth.google.error.signup_disabled",
  staff_account: "auth.google.error.staff_account",
  identity_conflict: "auth.google.error.identity_conflict",
  rate_limited: "auth.google.error.rate_limited",
  server_error: "auth.google.error.generic",
};

/** Firebase SDK error codes → translated copy. */
const FIREBASE_ERROR_KEYS: Record<string, keyof Dictionary> = {
  "auth/popup-closed-by-user": "auth.google.error.popup_closed",
  "auth/cancelled-popup-request": "auth.google.error.popup_closed",
  "auth/popup-blocked": "auth.google.error.popup_blocked",
  "auth/unauthorized-domain": "auth.google.error.unauthorized_domain",
  "auth/network-request-failed": "auth.google.error.network",
  "auth/too-many-requests": "auth.google.error.rate_limited",
  "auth/operation-not-allowed": "auth.google.error.provider_not_allowed",
  "auth/account-exists-with-different-credential": "auth.google.error.identity_conflict",
  "auth/internal-error": "auth.google.error.generic",
};

type ExchangeResponse = {
  ok?: boolean;
  redirectTo?: string;
  error?: string;
} | null;

export function GoogleSignInButton({
  next,
  mode = "login",
  className,
}: {
  next?: string | null;
  mode?: "login" | "signup";
  className?: string;
}) {
  const t = useT();
  const router = useRouter();
  const [pending, setPending] = useState(false);
  const [errorKey, setErrorKey] = useState<keyof Dictionary | null>(null);

  async function handleClick() {
    if (pending) return;
    setPending(true);
    setErrorKey(null);
    beginSessionExchange();

    try {
      const credential = await signInWithGoogle();
      const idToken = await firebaseIdToken(credential.user);

      const response = await fetch("/api/auth/firebase", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ idToken, next: next ?? undefined }),
        credentials: "same-origin",
      });
      const data = (await response.json().catch(() => null)) as ExchangeResponse;

      if (!response.ok || !data?.ok) {
        // Do not leave a Firebase-only session behind that would silently
        // retry on the next page load.
        await signOutOfFirebase();
        setErrorKey(SERVER_ERROR_KEYS[data?.error ?? ""] ?? "auth.google.error.generic");
        return;
      }

      sessionStorage.removeItem(FIREBASE_SYNC_FAILURE_KEY);
      router.replace(data.redirectTo ?? "/account");
      router.refresh();
    } catch (error) {
      const code =
        typeof error === "object" && error !== null && "code" in error
          ? String((error as { code?: unknown }).code)
          : "";
      setErrorKey(FIREBASE_ERROR_KEYS[code] ?? "auth.google.error.generic");
    } finally {
      endSessionExchange();
      setPending(false);
    }
  }

  return (
    <div className={`google-auth${className ? ` ${className}` : ""}`}>
      <Button
        type="button"
        variant="outline"
        className="google-button"
        onClick={handleClick}
        disabled={pending}
        aria-busy={pending}
      >
        {pending ? <Loader2 className="animate-spin" /> : <GoogleMark />}
        <span>
          {pending
            ? t("auth.google.signingIn")
            : mode === "signup"
              ? t("auth.google.signup")
              : t("auth.google.continue")}
        </span>
      </Button>
      {errorKey && (
        <p className="form-error" role="alert">
          {t(errorKey)}
        </p>
      )}
    </div>
  );
}
