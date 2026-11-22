-- Google sign-in for staff/admin console accounts.
-- Only accounts an administrator has already provisioned can use it: the flow
-- links the Google identity to an existing `users` row, it never creates one.
ALTER TABLE "users"
  ADD COLUMN IF NOT EXISTS "firebase_uid" TEXT,
  ADD COLUMN IF NOT EXISTS "auth_provider" TEXT;

-- Null for password-only staff; one Firebase identity can own at most one row.
CREATE UNIQUE INDEX IF NOT EXISTS "users_firebase_uid_key" ON "users"("firebase_uid");
