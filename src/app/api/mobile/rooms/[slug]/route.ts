import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { loadHotelProfile, loadPublicRoomTypes } from "@/server/public/catalog";
import { getDefaultHotel, getPublishedHotelBySlug } from "@/server/public/hotels";

/**
 * One public room type for the mobile room-detail screen.
 *
 *   GET /api/mobile/rooms/<slug>[?hotel=<slug>]
 *
 * Reuses the public catalogue mapper so images, amenities, bedding and suite
 * flags stay identical to the website.
 */
export async function GET(
  request: Request,
  context: { params: Promise<{ slug: string }> },
) {
  try {
    const { slug } = await context.params;
    const hotelSlug = new URL(request.url).searchParams.get("hotel");
    const hotelRow = hotelSlug
      ? await getPublishedHotelBySlug(hotelSlug)
      : await getDefaultHotel();
    if (!hotelRow || hotelRow.publicationStatus !== "PUBLISHED") {
      return NextResponse.json({ error: "not_found" }, { status: 404 });
    }

    const [hotel, rooms] = await Promise.all([
      loadHotelProfile(hotelRow.id),
      loadPublicRoomTypes(hotelRow.id),
    ]);
    const room = rooms.find((candidate) => candidate.slug === slug);
    if (!room) return NextResponse.json({ error: "not_found" }, { status: 404 });

    const inventory = await prisma.room.findMany({
      where: { roomType: { hotelId: hotelRow.id, slug } },
      orderBy: { roomNumber: "asc" },
      select: { id: true, roomNumber: true, floor: true, status: true },
    });

    return NextResponse.json({ hotel, room, inventory });
  } catch (error) {
    console.error("[mobile/rooms]", error);
    return NextResponse.json({ error: "internal" }, { status: 500 });
  }
}
