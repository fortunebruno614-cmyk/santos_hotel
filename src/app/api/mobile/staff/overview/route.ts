import { NextResponse } from "next/server";
import { guardApi, guardTenantHotel } from "@/server/auth/api";
import { AppRole, Permissions } from "@/server/auth/roles";
import { getDashboard } from "@/server/console/dashboard";

/**
 * Mobile staff home: today's operational snapshot.
 *
 *   GET /api/mobile/staff/overview
 *
 * Uses the exact dashboard service behind `/admin` (arrivals, departures,
 * in-house, occupancy, housekeeping and the 7-night room board), scoped to the
 * staff member's tenant hotel.
 */
export async function GET() {
  const auth = await guardApi({
    route: "/api/mobile/staff/overview",
    roles: [AppRole.STAFF, AppRole.ADMIN],
    permission: Permissions.MANAGE_RESERVATIONS,
  });
  if (auth instanceof NextResponse) return auth;

  const tenant = await guardTenantHotel(auth, Permissions.MANAGE_RESERVATIONS);
  if (tenant instanceof NextResponse) return tenant;

  try {
    return NextResponse.json(await getDashboard(tenant.hotelId));
  } catch (error) {
    console.error("[mobile/staff/overview]", error);
    return NextResponse.json({ error: "internal" }, { status: 500 });
  }
}
