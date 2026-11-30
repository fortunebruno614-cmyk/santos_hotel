import { NextResponse } from "next/server";
import {
  loadAvailabilityListing,
  parsePublicStay,
} from "@/server/public/search";
import { loadHotelProfile, loadPublicRoomTypes } from "@/server/public/catalog";
import { getDefaultHotel, getPublishedHotelBySlug } from "@/server/public/hotels";

/**
 * Mobile availability listing.
 *
 *   GET /api/mobile/availability?checkIn=2026-12-10&checkOut=2026-12-12
 *       &adults=2&children=0&hotel=santo-hotel
 *
 * Reuses the exact service behind `/search` (availability engine + rate
 * pricing + public catalogue), so a price shown in the app is the same price
 * the checkout transaction will re-validate.
 */
export async function GET(request: Request) {
  try {
    const params = new URL(request.url).searchParams;
    const hotelSlug = params.get("hotel");
    const hotelRow = hotelSlug
      ? await getPublishedHotelBySlug(hotelSlug)
      : await getDefaultHotel();
    if (!hotelRow || hotelRow.publicationStatus !== "PUBLISHED") {
      return NextResponse.json({ error: "not_found" }, { status: 404 });
    }

    const parsed = parsePublicStay({
      checkIn: params.get("checkIn") ?? undefined,
      checkOut: params.get("checkOut") ?? undefined,
      adults: params.get("adults") ?? undefined,
      children: params.get("children") ?? undefined,
      rooms: params.get("rooms") ?? undefined,
    });

    if (!parsed.stay) {
      const [rooms, hotel] = await Promise.all([
        loadPublicRoomTypes(hotelRow.id),
        loadHotelProfile(hotelRow.id),
      ]);
      return NextResponse.json({
        mode: "listing",
        rooms,
        currency: hotel.currency,
        error: parsed.error,
        hotel,
      });
    }

    const [{ rooms, currency, error }, hotel] = await Promise.all([
      loadAvailabilityListing(parsed.stay, hotelRow.id),
      loadHotelProfile(hotelRow.id),
    ]);
    return NextResponse.json({
      mode: "availability",
      rooms,
      currency,
      error,
      hotel,
      stay: parsed.stay,
    });
  } catch (error) {
    console.error("[mobile/availability]", error);
    return NextResponse.json({ error: "internal" }, { status: 500 });
  }
}
