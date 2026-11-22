-- Room photo uploads from the admin console.
-- Bytes live inline (like KYC evidence) because P7 has no object storage; the
-- public route /api/public/room-images/[id] streams them. URL-only rows
-- (the seeded /images/*.jpg catalogue) keep data/mime_type/byte_size NULL.
ALTER TABLE "room_images"
  ADD COLUMN IF NOT EXISTS "data" BYTEA,
  ADD COLUMN IF NOT EXISTS "mime_type" TEXT,
  ADD COLUMN IF NOT EXISTS "byte_size" INTEGER;
