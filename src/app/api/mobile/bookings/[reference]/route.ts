import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { prisma } from "@/lib/prisma";
import { getCurrentSession } from "@/server/auth/dal";
import {
  BOOKING_CLAIM_COOKIE,
  verifyBookingClaim,
} from "@/server/booking/claim";
import {
  BookingError,
  getBookingDetailByReference,
  type BookingViewer,
} from "@/server/booking/service";
import { fallbackImageForSlug } from "@/lib/hotel";
import { loadHotelProfile } from "@/server/public/catalog";

/**
 * Mobile confirmation / reservation detail.
 *
 *   GET /api/mobile/bookings/<SH-YYYY-NNNNNN>
 *
 * Same authorization as the web confirmation page: the signed `booking_claim`
 * cookie minted at checkout, or a signed-in guest who owns the reservation.
 * Staff read reservations through `/api/staff/bookings/{id}` instead.
 */
export async function GET(
  request: Request,
  context: { params: Promise<{ reference: string }> },
) {
  try {
    const { reference } = await context.params;
    const cookieStore = await cookies();
    const claim = await verifyBookingClaim(cookieStore.get(BOOKING_CLAIM_COOKIE)?.value);
    const session = await getCurrentSession();

    let viewer: BookingViewer | null = null;
    if (claim && claim.reference === reference) {
      viewer = { kind: "guest", guestId: claim.guestId };
    } else if (session?.kind === "guest" && session.guestId) {
      viewer = { kind: "guest", guestId: session.guestId };
    }
    if (!viewer) return NextResponse.json({ error: "not_found" }, { status: 404 });

    let detail;
    try {
      detail = await getBookingDetailByReference(reference, viewer);
    } catch (error) {
      if (error instanceof BookingError && error.code === "booking_not_found") {
        return NextResponse.json({ error: "not_found" }, { status: 404 });
      }
      throw error;
    }

    const roomName = detail.rooms[0]?.roomTypeName;
    const roomType = roomName
      ? await prisma.roomType.findFirst({
          where: { name: roomName, hotelId: detail.hotelId },
          include: {
            images: { orderBy: { sortOrder: "asc" }, select: { url: true }, take: 1 },
          },
        })
      : null;
    const hotel = detail.hotelId ? await loadHotelProfile(detail.hotelId) : null;

    return NextResponse.json({
      booking: detail,
      roomImage: roomType?.images[0]?.url ?? fallbackImageForSlug(roomType?.slug ?? ""),
      hotel,
    });
  } catch (error) {
    console.error("[mobile/bookings]", error);
    return NextResponse.json({ error: "internal" }, { status: 500 });
  }
}
