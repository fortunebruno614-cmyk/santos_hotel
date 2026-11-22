import { randomUUID } from "node:crypto";
import { prisma } from "@/lib/prisma";
import { writeAuditLog } from "@/server/audit/write";
import { ConsoleError } from "@/server/console/errors";
import { requireHotelContext } from "@/server/pricing/context";

/**
 * Room-type photography (P7).
 *
 * Photos belong to the *room type* (`room_images`), because every physical room
 * of a category shares the same photography on the public site. Uploaded bytes
 * are stored inline (like KYC evidence) — the project has no object storage yet
 * — and streamed by `GET /api/public/room-images/[id]`. URL-only rows from the
 * seed catalogue keep working unchanged.
 */

export const ROOM_IMAGE_MAX_BYTES = 5 * 1024 * 1024;

export const ROOM_IMAGE_MIME_TYPES = [
  "image/jpeg",
  "image/png",
  "image/webp",
  "image/avif",
] as const;

export type RoomImageMimeType = (typeof ROOM_IMAGE_MIME_TYPES)[number];

export const ROOM_IMAGE_PUBLIC_PREFIX = "/api/public/room-images";

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function isUuid(value: string): boolean {
  return UUID_PATTERN.test(value);
}

function ascii(data: Uint8Array, start: number, end: number): string {
  return String.fromCharCode(...data.slice(start, end));
}

/**
 * Trusts the bytes, not the browser-supplied MIME type: only real JPEG/PNG/
 * WebP/AVIF signatures are accepted. SVG is deliberately not allowed (it can
 * carry script and would be served same-origin).
 */
function sniffImageType(data: Uint8Array): RoomImageMimeType | null {
  if (data.length >= 3 && data[0] === 0xff && data[1] === 0xd8 && data[2] === 0xff) {
    return "image/jpeg";
  }
  if (
    data.length >= 8 &&
    data[0] === 0x89 &&
    data[1] === 0x50 &&
    data[2] === 0x4e &&
    data[3] === 0x47
  ) {
    return "image/png";
  }
  if (data.length >= 12 && ascii(data, 0, 4) === "RIFF" && ascii(data, 8, 12) === "WEBP") {
    return "image/webp";
  }
  // ISO-BMFF: ....ftypavif / ....ftypavis
  if (data.length >= 12 && ascii(data, 4, 11) === "ftypavi") {
    return "image/avif";
  }
  return null;
}

async function roomTypeInHotel(hotelId: string, roomTypeId: string) {
  if (!isUuid(roomTypeId)) throw new ConsoleError("not_found", "room type not found");
  const roomType = await prisma.roomType.findFirst({
    where: { id: roomTypeId, hotelId },
    select: { id: true, name: true },
  });
  if (!roomType) throw new ConsoleError("not_found", "room type not found");
  return roomType;
}

export type RoomImageUpload = {
  data: Uint8Array;
  mimeType: string;
};

export async function addRoomTypeImage(
  hotelId: string,
  roomTypeId: string,
  upload: RoomImageUpload,
  actor: { userId: string },
) {
  const hotel = await requireHotelContext(hotelId);
  const roomType = await roomTypeInHotel(hotelId, roomTypeId);

  if (upload.data.byteLength === 0) {
    throw new ConsoleError("invalid_body", "the uploaded file is empty");
  }
  if (upload.data.byteLength > ROOM_IMAGE_MAX_BYTES) {
    throw new ConsoleError("invalid_body", "the uploaded image is larger than 5 MB");
  }
  const mimeType = sniffImageType(upload.data);
  if (!mimeType) {
    throw new ConsoleError("invalid_body", "the file is not a JPEG, PNG, WebP or AVIF image");
  }

  const id = randomUUID();
  const last = await prisma.roomImage.aggregate({
    where: { roomTypeId },
    _max: { sortOrder: true },
  });

  const created = await prisma.roomImage.create({
    data: {
      id,
      roomTypeId,
      // The public URL is stable for the lifetime of the row; bytes are immutable.
      url: `${ROOM_IMAGE_PUBLIC_PREFIX}/${id}`,
      altText: null,
      sortOrder: (last._max.sortOrder ?? -1) + 1,
      data: new Uint8Array(upload.data),
      mimeType,
      byteSize: upload.data.byteLength,
    },
    select: { id: true, url: true, altText: true },
  });

  await writeAuditLog({
    userId: actor.userId,
    organizationId: hotel.organizationId,
    hotelId,
    action: "room_image.create",
    entityType: "room_image",
    entityId: created.id,
    newValues: {
      roomTypeId,
      roomType: roomType.name,
      mimeType,
      byteSize: upload.data.byteLength,
      url: created.url,
    },
  });

  return created;
}

export async function deleteRoomTypeImage(
  hotelId: string,
  roomTypeId: string,
  imageId: string,
  actor: { userId: string },
) {
  const hotel = await requireHotelContext(hotelId);
  const roomType = await roomTypeInHotel(hotelId, roomTypeId);

  if (!isUuid(imageId)) throw new ConsoleError("not_found", "image not found");
  const image = await prisma.roomImage.findFirst({
    where: { id: imageId, roomTypeId },
    select: { id: true, url: true, altText: true, mimeType: true, byteSize: true },
  });
  if (!image) throw new ConsoleError("not_found", "image not found");

  await prisma.roomImage.delete({ where: { id: imageId } });

  await writeAuditLog({
    userId: actor.userId,
    organizationId: hotel.organizationId,
    hotelId,
    action: "room_image.delete",
    entityType: "room_image",
    entityId: imageId,
    oldValues: {
      roomTypeId,
      roomType: roomType.name,
      mimeType: image.mimeType,
      byteSize: image.byteSize,
      url: image.url,
      altText: image.altText,
    },
  });

  return { id: imageId };
}

/** Public byte stream. URL-only catalogue rows have no bytes and answer 404. */
export async function getPublicRoomImage(id: string) {
  if (!isUuid(id)) return null;
  return prisma.roomImage.findUnique({
    where: { id },
    select: { data: true, mimeType: true },
  });
}
