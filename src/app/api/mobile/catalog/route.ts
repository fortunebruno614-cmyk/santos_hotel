import { NextResponse } from "next/server";
import {
  loadHotelProfile,
  loadPublicRoomTypes,
  loadRoomsInventory,
} from "@/server/public/catalog";
import { getDefaultHotel, getPublishedHotelBySlug } from "@/server/public/hotels";
import { getContent } from "@/server/console/settings";
import { requireHotelContext } from "@/server/pricing/context";

/**
 * Mobile catalogue bootstrap.
 *
 *   GET /api/mobile/catalog[?hotel=<slug>]
 *
 * Returns the same shapes the server-rendered public pages already use
 * (`loadHotelProfile`, `loadPublicRoomTypes`, `loadRoomsInventory`) plus the
 * editable site content the mobile shell renders. Read-only and public; booking
 * pricing/availability still go through the existing public APIs.
 */
export async function GET(request: Request) {
  try {
    const slug = new URL(request.url).searchParams.get("hotel");
    const hotelRow = slug ? await getPublishedHotelBySlug(slug) : await getDefaultHotel();
    if (!hotelRow || hotelRow.publicationStatus !== "PUBLISHED") {
      return NextResponse.json({ error: "not_found" }, { status: 404 });
    }

    const [hotel, rooms, inventory, context, hero, intro, footer] = await Promise.all([
      loadHotelProfile(hotelRow.id),
      loadPublicRoomTypes(hotelRow.id),
      loadRoomsInventory(hotelRow.id),
      requireHotelContext(hotelRow.id),
      getContent("home.hero", hotelRow.id),
      getContent("rooms.intro", hotelRow.id),
      getContent("site.footer", hotelRow.id),
    ]);

    return NextResponse.json({
      hotel: {
        ...hotel,
        description: hotelRow.description,
        maxRoomsPerBooking: context.maxRoomsPerBooking,
        guestCancellationEnabled: context.guestCancellationEnabled,
        taxRatePercent: context.taxRatePercent,
        serviceFee: context.serviceFee,
      },
      rooms,
      inventory,
      content: { hero, intro, footer },
      gallery: [
        "/images/santo-lobby.jpg",
        "/images/santo-pool.jpg",
        "/images/santo-room.jpg",
        "/images/santo-suite.jpg",
        "/images/santo-twin.jpg",
      ],
    });
  } catch (error) {
    console.error("[mobile/catalog]", error);
    return NextResponse.json({ error: "internal" }, { status: 500 });
  }
}
