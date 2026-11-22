-- Room numbers are unique per property, not per database.
-- A multi-tenant install legitimately has "101" at more than one hotel; the old
-- global unique index rejected the second one with a misleading "already taken".
DROP INDEX IF EXISTS "rooms_room_number_key";

CREATE UNIQUE INDEX IF NOT EXISTS "rooms_hotel_id_room_number_key"
  ON "rooms" ("hotel_id", "room_number");
