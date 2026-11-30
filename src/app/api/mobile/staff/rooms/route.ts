import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { guardApi, guardTenantHotel } from "@/server/auth/api";
import { AppRole, Permissions } from "@/server/auth/roles";
import { allowedRoomTransitions } from "@/server/booking/policy";

/**
 * Mobile housekeeping / room board.
 *
 *   GET /api/mobile/staff/rooms
 *
 * Lists the tenant's physical rooms with the legal next statuses. Status
 * updates still go through the existing `PATCH /api/staff/rooms/{id}` endpoint
 * so the transition policy and audit trail stay in one place.
 */
export async function GET() {
  const auth = await guardApi({
    route: "/api/mobile/staff/rooms",
    roles: [AppRole.STAFF, AppRole.ADMIN],
    permission: Permissions.MANAGE_ROOMS,
  });
  if (auth instanceof NextResponse) return auth;

  const tenant = await guardTenantHotel(auth, Permissions.MANAGE_ROOMS);
  if (tenant instanceof NextResponse) return tenant;

  try {
    const rooms = await prisma.room.findMany({
      where: { roomType: { hotelId: tenant.hotelId } },
      orderBy: { roomNumber: "asc" },
      include: { roomType: { select: { name: true, slug: true } } },
    });

    return NextResponse.json({
      rooms: rooms.map((room) => ({
        id: room.id,
        roomNumber: room.roomNumber,
        floor: room.floor,
        status: room.status,
        notes: room.notes,
        roomTypeName: room.roomType.name,
        roomTypeSlug: room.roomType.slug,
        allowedTransitions: allowedRoomTransitions(room.status),
      })),
    });
  } catch (error) {
    console.error("[mobile/staff/rooms]", error);
    return NextResponse.json({ error: "internal" }, { status: 500 });
  }
}
