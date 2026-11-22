"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Card, CardBody, CardHeader, Field } from "@/components/admin/ui";
import { Button } from "@/components/ui/button";

const ERROR_MESSAGES: Record<string, string> = {
  invalid_body: "Enter a valid email address.",
  not_found: "No hotel row — run the database seed.",
  internal: "The notification e-mail could not be saved.",
};

/**
 * Per-hotel alert recipient. Stored on the hotel row (not an environment
 * variable) so each tenant team controls its own inbox.
 */
export function NotificationEmailForm({ initialEmail }: { initialEmail: string }) {
  const router = useRouter();
  const [email, setEmail] = useState(initialEmail);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [saved, setSaved] = useState(false);

  async function submit(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setBusy(true);
    setError(null);
    setSaved(false);

    try {
      const response = await fetch("/api/admin/settings", {
        method: "PATCH",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ notificationEmail: email.trim() || null }),
      });
      const data = (await response.json().catch(() => ({}))) as { error?: string };
      if (!response.ok) {
        setError(ERROR_MESSAGES[data.error ?? ""] ?? ERROR_MESSAGES.internal);
        return;
      }
      setSaved(true);
      router.refresh();
    } catch {
      setError(ERROR_MESSAGES.internal);
    } finally {
      setBusy(false);
    }
  }

  return (
    <Card>
      <CardHeader
        title="Where reservation alerts go"
        description="New bookings, cancellations and payments are emailed to this address. Set an address to opt in; while it is empty, admin alerts are paused (guests still receive their emails)."
      />
      <CardBody>
        <form onSubmit={submit} className="space-y-4">
          <Field label="Notification e-mail" className="max-w-md">
            <input
              type="email"
              value={email}
              onChange={(event) => setEmail(event.target.value)}
              placeholder="admin@your-domain.com"
            />
          </Field>
          <div className="flex flex-wrap items-center gap-3">
            <Button type="submit" disabled={busy} size="sm">
              {busy ? "Saving…" : "Save recipient"}
            </Button>
            {saved && <p className="text-sm text-emerald-700">Notification e-mail saved.</p>}
            {error && <p className="text-sm text-red-700">{error}</p>}
          </div>
          {!email.trim() && (
            <p className="text-xs text-muted-foreground">
              Admin alerts are paused until an address is saved.
            </p>
          )}
        </form>
      </CardBody>
    </Card>
  );
}
