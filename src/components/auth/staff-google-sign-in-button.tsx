"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Loader2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { GoogleMark } from "@/components/auth/google-mark";
import {
  beginSessionExchange,
  endSessionExchange,
  FIREBASE_SYNC_FAILURE_KEY,
  firebaseIdToken,
  signInWithGoogle,
  signOutOfFirebase,
} from "@/lib/firebase/client";

export type StaffSignInPortal = "tenant" | "platform";

/** API error codes → plain copy (the console sign-in doors are English-only). */
const SERVER_ERRORS: Record<string, string> = {
  not_provisioned:
    "No staff account uses this Google e-mail. Ask an administrator to add it, or sign in with your password.",
  no_membership: "This account is not an active member of a hotel organization.",
  not_operator: "This account is not a Santo platform operator.",
  account_disabled: "This account has been deactivated. Contact an administrator.",
  identity_conflict:
    "This Google account is linked to a different staff account. Ask an administrator to resolve it.",
  email_missing: "Google did not share an e-mail address for this account.",
  email_unverified: "This Google e-mail address is not verified.",
  provider_not_allowed: "Please use the Google sign-in button.",
  invalid_token: "Google sign-in could not be verified. Please try again.",
  rate_limited: "Too many attempts. Please wait a few minutes and try again.",
  server_error: "Sign-in failed. Please try again.",
};

/** Firebase SDK error codes → plain copy. */
const FIREBASE_ERRORS: Record<string, string> = {
  "auth/popup-closed-by-user": "Google sign-in was closed before it finished.",
  "auth/cancelled-popup-request": "Google sign-in was cancelled.",
  "auth/popup-blocked":
    "Your browser blocked the Google popup. Allow popups for this site and try again.",
  "auth/unauthorized-domain": "This domain is not authorised for Google sign-in.",
  "auth/network-request-failed": "Network error. Check your connection and try again.",
  "auth/too-many-requests": "Too many attempts. Please wait a few minutes and try again.",
  "auth/operation-not-allowed": "Google sign-in is not enabled for this Firebase project.",
  "auth/account-exists-with-different-credential":
    "This e-mail already uses a different sign-in method.",
  "auth/internal-error": "Sign-in failed. Please try again.",
};

type ExchangeResponse = {
  ok?: boolean;
  redirectTo?: string;
  error?: string;
} | null;

/**
 * "Continue with Google" for the staff/admin and platform consoles.
 *
 * It posts to the staff-only exchange (`/api/auth/firebase/staff`), which never
 * creates an account: the Google e-mail must already belong to an active staff
 * user. On success the server issues the app's normal signed `session` cookie,
 * so the proxy, access map and guards behave exactly as for password sign-in.
 */
export function StaffGoogleSignInButton({
  portal = "tenant",
  orgSlug,
  next,
  label,
  className,
}: {
  portal?: StaffSignInPortal;
  /** Organization-branded door (`/h/[orgSlug]/login`) membership proof. */
  orgSlug?: string;
  next?: string | null;
  label?: string;
  className?: string;
}) {
  const router = useRouter();
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function handleClick() {
    if (pending) return;
    setPending(true);
    setError(null);
    beginSessionExchange();

    try {
      const credential = await signInWithGoogle();
      const idToken = await firebaseIdToken(credential.user);

      const response = await fetch("/api/auth/firebase/staff", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          idToken,
          portal,
          ...(orgSlug ? { orgSlug } : {}),
          ...(next ? { next } : {}),
        }),
        credentials: "same-origin",
      });
      const data = (await response.json().catch(() => null)) as ExchangeResponse;

      if (!response.ok || !data?.ok) {
        // Do not leave a Firebase-only session behind that would silently
        // retry on the next public page load.
        await signOutOfFirebase();
        setError(SERVER_ERRORS[data?.error ?? ""] ?? "Sign-in failed. Please try again.");
        return;
      }

      sessionStorage.removeItem(FIREBASE_SYNC_FAILURE_KEY);
      router.replace(data.redirectTo ?? (portal === "platform" ? "/platform" : "/admin"));
      router.refresh();
    } catch (caught) {
      const code =
        typeof caught === "object" && caught !== null && "code" in caught
          ? String((caught as { code?: unknown }).code)
          : "";
      setError(FIREBASE_ERRORS[code] ?? "Sign-in failed. Please try again.");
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
        <span>{pending ? "Signing in…" : (label ?? "Continue with Google")}</span>
      </Button>
      {error && (
        <p className="text-center text-xs leading-5 text-red-600" role="alert">
          {error}
        </p>
      )}
    </div>
  );
}
