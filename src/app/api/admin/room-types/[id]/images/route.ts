import { NextResponse } from "next/server";
import { guardApi, guardTenantHotel } from "@/server/auth/api";
import { hotelOfRoomType } from "@/server/auth/tenancy";
import { AppRole, Permissions } from "@/server/auth/roles";
import {
  addRoomTypeImage,
  isUuid,
  ROOM_IMAGE_MAX_BYTES,
  ROOM_IMAGE_MIME_TYPES,
  type RoomImageMimeType,
} from "@/server/console/room-images";
import { consoleErrorResponse } from "@/server/console/errors";

type Params = { params: Promise<{ id: string }> };

/**
 * Upload a photo for a room type (multipart/form-data, field `file`).
 *
 *   POST /api/admin/room-types/[id]/images
 *
 * Photos belong to the category, so every physical room of that type shows them
 * on the public site. The bytes are stored inline and streamed by
 * `GET /api/public/room-images/[id]`.
 */
export async function POST(request: Request, { params }: Params) {
  const auth = await guardApi({
    route: "/api/admin/room-types/[id]/images",
    roles: [AppRole.STAFF, AppRole.ADMIN],
    permission: Permissions.MANAGE_ROOMS,
  });
  if (auth instanceof NextResponse) return auth;

  const { id } = await params;
  if (!isUuid(id)) {
    return NextResponse.json({ error: "not_found" }, { status: 404 });
  }

  const tenant = await guardTenantHotel(auth, Permissions.MANAGE_ROOMS, () =>
    hotelOfRoomType(id),
  );
  if (tenant instanceof NextResponse) return tenant;

  let form: FormData;
  try {
    form = await request.formData();
  } catch {
    return NextResponse.json({ error: "invalid_body" }, { status: 422 });
  }

  const file = form.get("file");
  if (!(file instanceof File) || file.size === 0) {
    return NextResponse.json({ error: "file_required" }, { status: 422 });
  }
  if (file.size > ROOM_IMAGE_MAX_BYTES) {
    return NextResponse.json({ error: "file_too_large" }, { status: 413 });
  }
  if (!ROOM_IMAGE_MIME_TYPES.includes(file.type as RoomImageMimeType)) {
    return NextResponse.json({ error: "file_type_not_allowed" }, { status: 415 });
  }

  const data = new Uint8Array(await file.arrayBuffer());

  try {
    const image = await addRoomTypeImage(
      tenant.hotelId,
      id,
      { data, mimeType: file.type },
      { userId: auth.userId! },
    );
    return NextResponse.json({ image }, { status: 201 });
  } catch (error) {
    return consoleErrorResponse(error);
  }
}
