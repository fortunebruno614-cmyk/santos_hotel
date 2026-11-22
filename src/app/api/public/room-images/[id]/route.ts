import { NextResponse } from "next/server";
import { getPublicRoomImage } from "@/server/console/room-images";

type Params = { params: Promise<{ id: string }> };

/**
 * Public stream for photos uploaded through the admin console.
 *
 *   GET /api/public/room-images/[id]
 *
 * The id is immutable and the bytes never change, so responses are cacheable
 * forever. `nosniff` keeps a mislabelled payload from being interpreted as
 * HTML on the site's origin.
 */
export async function GET(_request: Request, { params }: Params) {
  const { id } = await params;
  const image = await getPublicRoomImage(id);
  if (!image?.data?.byteLength || !image.mimeType) {
    return NextResponse.json({ error: "not_found" }, { status: 404 });
  }

  const bytes = new Uint8Array(image.data);
  return new NextResponse(bytes, {
    headers: {
      "content-type": image.mimeType,
      "content-length": String(bytes.byteLength),
      "cache-control": "public, max-age=31536000, immutable",
      "x-content-type-options": "nosniff",
    },
  });
}
