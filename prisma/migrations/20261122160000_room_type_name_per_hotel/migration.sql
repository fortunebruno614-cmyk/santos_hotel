-- Room-type names are unique per property.
-- "Deluxe King" may exist at more than one hotel; the old global unique index
-- made the second property's save fail with a misleading conflict.
-- Slugs stay globally unique because /rooms/[slug] is a public URL.
DROP INDEX IF EXISTS "room_types_name_key";

CREATE UNIQUE INDEX IF NOT EXISTS "room_types_hotel_id_name_key"
  ON "room_types" ("hotel_id", "name");
