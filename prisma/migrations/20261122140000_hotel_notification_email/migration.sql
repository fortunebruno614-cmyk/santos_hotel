-- Per-hotel recipient for reservation/payment alerts. The existing public
-- `email` column stays customer-facing; a NULL notification_email falls back
-- to it, then to the organization's active administrators.
ALTER TABLE "hotels"
  ADD COLUMN IF NOT EXISTS "notification_email" TEXT;
