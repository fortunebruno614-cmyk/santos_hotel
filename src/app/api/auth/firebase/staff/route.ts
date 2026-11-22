import { NextResponse } from "next/server";
import { setSessionCookie } from "@/server/auth/service";
import {
  FirebaseAuthError,
  signInStaffWithFirebase,
  verifyFirebaseIdToken,
  type FirebaseAuthErrorCode,
  type StaffSignInPortal,
} from "@/server/auth/firebase";
import { auditLogin, auditLoginFailed } from "@/server/audit/write";
import { clientIp } from "@/server/auth/request";
import { clearFailedLogins, loginThrottleState, recordFailedLogin } from "@/server/auth/throttle";
import { resolvePostLoginPath, sanitizeNextPath } from "@/config/access-map";

const THROTTLE_KEY = "firebase-google-staff";

// Same door-name format as the password action (src/server/auth/actions.ts).
const ORG_SLUG_PATTERN = /^[a-z0-9]+(?:-[a-z0-9]+)*$/i;

type ErrorCode = FirebaseAuthErrorCode | "invalid_body" | "rate_limited" | "server_error";

function errorStatus(code: ErrorCode) {
  if (code === "invalid_token") return 401;
  if (code === "invalid_body") return 400;
  if (code === "rate_limited") return 429;
  if (code === "identity_conflict") return 409;
  if (code === "server_error") return 500;
  return 403;
}

function jsonError(code: ErrorCode, retryAfterSec?: number) {
  return NextResponse.json(
    { ok: false, error: code },
    {
      status: errorStatus(code),
      headers: {
        "cache-control": "no-store",
        ...(retryAfterSec ? { "retry-after": String(retryAfterSec) } : {}),
      },
    },
  );
}

/** Accept only same-origin browser requests (login CSRF defence). */
function isSameOrigin(request: Request) {
  const origin = request.headers.get("origin");
  if (!origin) return true; // non-browser clients and same-origin form posts omit it
  try {
    return new URL(origin).origin === new URL(request.url).origin;
  } catch {
    return false;
  }
}

function readPortal(value: unknown): StaffSignInPortal {
  return value === "platform" ? "platform" : "tenant";
}

/** The slug only selects the door; membership is always re-read server-side. */
function readOrgSlug(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const slug = value.trim();
  return slug.length <= 80 && ORG_SLUG_PATTERN.test(slug) ? slug : null;
}

/**
 * Exchanges a Firebase Google ID token for a *staff* session (`/staff/login`,
 * `/h/[orgSlug]/login`, `/platform/login`).
 *
 * Deliberately separate from `/api/auth/firebase` (the guest door): this route
 * never creates a principal. The verified Google e-mail must already belong to
 * an active, administrator-provisioned `users` row, and the portal decides
 * whether a tenant membership or a platform role is required. Everything after
 * sign-in — proxy.ts, the access map, audit logs — is unchanged.
 */
export async function POST(request: Request) {
  if (!isSameOrigin(request)) return jsonError("invalid_body");

  const contentType = request.headers.get("content-type") ?? "";
  if (!contentType.toLowerCase().includes("application/json")) {
    return jsonError("invalid_body");
  }

  const body = (await request.json().catch(() => null)) as
    | { idToken?: unknown; next?: unknown; portal?: unknown; orgSlug?: unknown }
    | null;
  const idToken = typeof body?.idToken === "string" ? body.idToken : "";
  if (!idToken || idToken.length > 10_000) return jsonError("invalid_body");

  const next = sanitizeNextPath(body?.next);
  const portal = readPortal(body?.portal);
  const orgSlug = readOrgSlug(body?.orgSlug);
  const ip = clientIp(request.headers);

  // Separate throttle key: guest attempts must not lock administrators out.
  const throttle = loginThrottleState(ip, THROTTLE_KEY);
  if (throttle.limited) {
    await auditLoginFailed("staff", THROTTLE_KEY, "rate_limited", ip);
    return jsonError("rate_limited", throttle.retryAfterSec);
  }

  try {
    const identity = await verifyFirebaseIdToken(idToken);
    const { payload, user } = await signInStaffWithFirebase(identity, { portal, orgSlug });

    clearFailedLogins(ip, THROTTLE_KEY);
    await setSessionCookie(payload);
    await auditLogin({ userId: user.id }, payload.role, user.email);

    return NextResponse.json(
      {
        ok: true,
        // The platform door always lands on /platform, exactly like the
        // password action; a platform operator who also has a tenant
        // membership must not be dropped into /admin.
        redirectTo: portal === "platform" ? "/platform" : resolvePostLoginPath(payload, next),
        user: { name: user.name, email: user.email },
      },
      { headers: { "cache-control": "no-store" } },
    );
  } catch (error) {
    if (error instanceof FirebaseAuthError) {
      recordFailedLogin(ip, THROTTLE_KEY);
      await auditLoginFailed("staff", THROTTLE_KEY, error.code, ip);
      return jsonError(error.code);
    }
    console.error("staff firebase sign-in failed", error);
    return jsonError("server_error");
  }
}
