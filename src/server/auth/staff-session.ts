import { prisma } from "@/lib/prisma";
import { AppRole } from "@/server/auth/roles";
import type { SessionPayload } from "@/server/auth/session";
import type { PlatformRole } from "@/generated/prisma/enums";

/**
 * Builds the staff session payload from the database.
 *
 * Used by both doors into the console — password (`authenticateStaff`) and
 * Google (`signInStaffWithFirebase`) — so the two can never disagree about the
 * role, platform role or tenant context a token carries. Memberships are read
 * here rather than trusted from input, which is what lets `isSessionValid`
 * revoke a session as soon as the membership or organization changes.
 *
 * Kept separate from `service.ts` so server-only auth logic that does not set
 * cookies (and its tests/scripts) does not need a Next request context.
 */
export type StaffAccount = {
  id: string;
  email: string;
  role: string;
  platformRole: PlatformRole | null;
};

export async function buildStaffSession(user: StaffAccount): Promise<SessionPayload> {
  const memberships = await prisma.organizationMember.findMany({
    where: {
      userId: user.id,
      status: "ACTIVE",
      organization: { status: "ACTIVE" },
    },
    orderBy: { createdAt: "asc" },
    select: { organizationId: true },
  });

  return {
    kind: "staff",
    role: user.role as AppRole,
    userId: user.id,
    email: user.email,
    ...(memberships[0] ? { orgId: memberships[0].organizationId } : {}),
    ...(user.platformRole ? { platformRole: user.platformRole } : {}),
  };
}
