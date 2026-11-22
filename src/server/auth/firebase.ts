import { createRemoteJWKSet, jwtVerify } from "jose";
import { AppRole } from "@/server/auth/roles";
import type { SessionPayload } from "@/server/auth/session";
import { normalizeEmail } from "@/server/auth/validation";
import { FIREBASE_PROJECT_ID } from "@/lib/firebase/config";
import { GUEST_ACCOUNTS_ENABLED } from "@/config/auth";
import { buildStaffSession } from "@/server/auth/staff-session";
import { prisma } from "@/lib/prisma";

/**
 * Firebase ID-token verification without the Firebase Admin SDK.
 *
 * ID tokens are RS256 JWTs signed by Google. Verifying against Google's public
 * JWKS means the deployment needs no service-account key: only the public
 * project id (already in `NEXT_PUBLIC_FIREBASE_PROJECT_ID`) is required.
 * `jose` caches the remote key set for us.
 */
const FIREBASE_JWKS = createRemoteJWKSet(
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"),
);

export type FirebaseAuthErrorCode =
  | "invalid_token"
  | "email_missing"
  | "email_unverified"
  | "provider_not_allowed"
  | "account_disabled"
  | "signup_disabled"
  | "staff_account"
  | "identity_conflict"
  | "not_provisioned"
  | "no_membership"
  | "not_operator";

export class FirebaseAuthError extends Error {
  constructor(readonly code: FirebaseAuthErrorCode) {
    super(code);
    this.name = "FirebaseAuthError";
  }
}

export type FirebaseIdentity = {
  uid: string;
  email: string;
  name: string | null;
  picture: string | null;
};

export async function verifyFirebaseIdToken(idToken: string): Promise<FirebaseIdentity> {
  let payload;
  try {
    ({ payload } = await jwtVerify(idToken, FIREBASE_JWKS, {
      algorithms: ["RS256"],
      audience: FIREBASE_PROJECT_ID,
      issuer: `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`,
    }));
  } catch {
    throw new FirebaseAuthError("invalid_token");
  }

  // https://firebase.google.com/docs/auth/admin/verify-id-tokens#verify_id_tokens_using_a_third-party_jwt_library
  const uid = typeof payload.sub === "string" ? payload.sub : "";
  if (!uid || uid.length > 128) throw new FirebaseAuthError("invalid_token");

  const email = typeof payload.email === "string" ? payload.email.trim() : "";
  if (!email) throw new FirebaseAuthError("email_missing");
  if (payload.email_verified !== true) throw new FirebaseAuthError("email_unverified");

  // This endpoint is the Google button only. Refusing other Firebase
  // providers keeps password/email-link accounts from bypassing the app's own
  // password policy and staff-invite rules.
  const firebase = payload.firebase as { sign_in_provider?: unknown } | undefined;
  if (firebase?.sign_in_provider !== "google.com") {
    throw new FirebaseAuthError("provider_not_allowed");
  }

  return {
    uid,
    email: normalizeEmail(email),
    name: typeof payload.name === "string" ? payload.name : null,
    picture: typeof payload.picture === "string" ? payload.picture : null,
  };
}

function splitDisplayName(name: string | null, email: string) {
  const cleaned = (name ?? "").replace(/\s+/g, " ").trim();
  const parts = cleaned ? cleaned.split(" ") : [];
  const local = email.split("@")[0]?.replace(/[^\p{L}\p{N}._-]/gu, "").slice(0, 80) || "Guest";
  return {
    firstName: (parts.shift() || local).slice(0, 80),
    lastName: parts.join(" ").slice(0, 80),
  };
}

function isUniqueViolation(error: unknown) {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    (error as { code?: unknown }).code === "P2002"
  );
}

type GuestAccount = {
  id: string;
  firstName: string;
  lastName: string;
  email: string | null;
  avatarUrl: string | null;
  isActive: boolean;
};

async function findOrCreateGuest(identity: FirebaseIdentity): Promise<{
  guest: GuestAccount;
  created: boolean;
}> {
  const byFirebaseUid = await prisma.guest.findUnique({ where: { firebaseUid: identity.uid } });
  if (byFirebaseUid) {
    if (!byFirebaseUid.isActive) throw new FirebaseAuthError("account_disabled");
    const guest = await prisma.guest.update({
      where: { id: byFirebaseUid.id },
      data: {
        avatarUrl: identity.picture ?? byFirebaseUid.avatarUrl,
        authProvider: "google",
        lastLoginAt: new Date(),
      },
    });
    return { guest, created: false };
  }

  const byEmail = await prisma.guest.findUnique({ where: { email: identity.email } });
  if (byEmail) {
    if (!byEmail.isActive) throw new FirebaseAuthError("account_disabled");
    // A different Google identity already owns this email. Never silently
    // overwrite the link — the guest must contact the hotel to resolve it.
    if (byEmail.firebaseUid && byEmail.firebaseUid !== identity.uid) {
      throw new FirebaseAuthError("identity_conflict");
    }
    const guest = await prisma.guest.update({
      where: { id: byEmail.id },
      data: {
        firebaseUid: identity.uid,
        avatarUrl: identity.picture ?? byEmail.avatarUrl,
        authProvider: "google",
        lastLoginAt: new Date(),
      },
    });
    return { guest, created: false };
  }

  const names = splitDisplayName(identity.name, identity.email);

  // Existing guests can always sign in; only *new* guest accounts respect the
  // same feature flag as the password signup form.
  if (!GUEST_ACCOUNTS_ENABLED) throw new FirebaseAuthError("signup_disabled");

  try {
    const guest = await prisma.guest.create({
      data: {
        firstName: names.firstName,
        lastName: names.lastName,
        email: identity.email,
        firebaseUid: identity.uid,
        avatarUrl: identity.picture,
        authProvider: "google",
        lastLoginAt: new Date(),
      },
    });
    return { guest, created: true };
  } catch (error) {
    // Two tabs can exchange the same first sign-in concurrently. The unique
    // email constraint decides the winner; the loser links to that row.
    if (!isUniqueViolation(error)) throw error;
    const winner = await prisma.guest.findUnique({ where: { email: identity.email } });
    if (!winner || winner.firebaseUid !== identity.uid) {
      throw new FirebaseAuthError("identity_conflict");
    }
    const guest = await prisma.guest.update({
      where: { id: winner.id },
      data: { lastLoginAt: new Date() },
    });
    return { guest, created: false };
  }
}

/**
 * Turns a verified Google identity into the app's existing guest session.
 *
 * Staff e-mails are refused here on purpose: the guest door must never mint an
 * admin console session. Staff use `signInStaffWithFirebase` at their own door.
 */
export async function signInGuestWithFirebase(identity: FirebaseIdentity) {
  const staff = await prisma.user.findUnique({
    where: { email: identity.email },
    select: { id: true, isActive: true },
  });
  if (staff?.isActive) throw new FirebaseAuthError("staff_account");

  const { guest, created } = await findOrCreateGuest(identity);

  const payload: SessionPayload = {
    kind: "guest",
    role: AppRole.GUEST,
    guestId: guest.id,
    email: guest.email ?? undefined,
  };

  return { payload, guest, created };
}

export type StaffSignInPortal = "tenant" | "platform";

/**
 * Turns a verified Google identity into a staff/admin session.
 *
 * Unlike the guest door this never creates an account: an administrator must
 * already have provisioned the `users` row. The first successful Google sign-in
 * binds the Firebase uid to that row; later sign-ins must present the same uid,
 * so a re-created Google identity cannot silently take over the account.
 *
 * `portal` decides which membership is required. An organization-branded door
 * (`/h/[orgSlug]/login`) additionally proves membership of *that* organization;
 * the slug only selects the door, exactly as in the password action.
 */
export async function signInStaffWithFirebase(
  identity: FirebaseIdentity,
  options: { portal?: StaffSignInPortal; orgSlug?: string | null } = {},
) {
  const portal = options.portal ?? "tenant";
  const orgSlug = options.orgSlug?.trim() || null;

  const linked = await prisma.user.findUnique({ where: { firebaseUid: identity.uid } });

  let account = linked;
  if (!account) {
    const byEmail = await prisma.user.findUnique({ where: { email: identity.email } });
    if (!byEmail) throw new FirebaseAuthError("not_provisioned");
    // A different Google identity already owns this staff e-mail. Never
    // silently re-link it — an administrator has to resolve the conflict.
    if (byEmail.firebaseUid && byEmail.firebaseUid !== identity.uid) {
      throw new FirebaseAuthError("identity_conflict");
    }
    account = byEmail;
  }
  if (!account.isActive) throw new FirebaseAuthError("account_disabled");

  // Prove the door before touching the row, so a rejected attempt cannot
  // refresh last_login_at or bind a Firebase identity.
  let tenantOrgId: string | undefined;
  if (portal === "platform") {
    if (!account.platformRole) throw new FirebaseAuthError("not_operator");
  } else {
    if (orgSlug) {
      const organization = await prisma.organization.findFirst({
        where: { slug: orgSlug, status: "ACTIVE" },
        select: { id: true },
      });
      if (!organization) throw new FirebaseAuthError("no_membership");
      tenantOrgId = organization.id;
    }

    const membership = await prisma.organizationMember.findFirst({
      where: {
        userId: account.id,
        status: "ACTIVE",
        organization: { status: "ACTIVE" },
        ...(tenantOrgId ? { organizationId: tenantOrgId } : {}),
      },
      orderBy: { createdAt: "asc" },
      select: { organizationId: true },
    });
    if (!membership) throw new FirebaseAuthError("no_membership");
    tenantOrgId = membership.organizationId;
  }

  const user = await prisma.user.update({
    where: { id: account.id },
    data: {
      firebaseUid: identity.uid,
      authProvider: "google",
      lastLoginAt: new Date(),
    },
  });

  const payload = await buildStaffSession(user);
  if (tenantOrgId) payload.orgId = tenantOrgId;
  return { payload, user };
}
