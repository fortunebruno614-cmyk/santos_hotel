import Link from "next/link";
import { Bell, Search } from "lucide-react";
import {
  EmptyState,
  PageHeader,
  Panel,
  PanelHeader,
  StatusPill,
  formatDateTime,
} from "@/components/platform/ui";
import { listPlatformNotifications } from "@/server/notifications/service";

const STATUSES = ["SENT", "FAILED", "PENDING"];

/**
 * Platform-wide notification inbox. Hotel teams receive their own reservation
 * alerts at the address they set in Admin → Notifications; this page is the
 * platform operator's read-only copy of everything the marketplace sent.
 */
export default async function PlatformNotificationsPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  const sp = await searchParams;
  const status = STATUSES.includes(sp.status ?? "") ? sp.status! : "";
  const query = (sp.q ?? "").trim().toLowerCase();

  const notifications = await listPlatformNotifications(250);
  const filtered = notifications.filter((notification) => {
    if (status && notification.status !== status) return false;
    if (!query) return true;
    return [
      notification.recipient,
      notification.subject ?? "",
      notification.hotel?.name ?? "",
      notification.organization?.name ?? "",
      notification.booking?.bookingReference ?? "",
    ]
      .join(" ")
      .toLowerCase()
      .includes(query);
  });

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Delivery inbox"
        title="Notifications"
        description="Every reservation and payment email sent by the marketplace, across all hotels. Hotel teams receive their own alerts at the address they set in Admin → Notifications."
      />

      <form
        method="get"
        action="/platform/notifications"
        className="flex flex-wrap items-end gap-2 rounded-2xl border border-white/[0.07] bg-[#111b2b] p-3"
      >
        <label className="flex min-w-56 flex-1 flex-col gap-1.5">
          <span className="text-[0.65rem] font-medium uppercase tracking-[0.12em] text-slate-500">
            Search
          </span>
          <div className="relative">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-3.5 -translate-y-1/2 text-slate-500" />
            <input
              name="q"
              defaultValue={sp.q ?? ""}
              placeholder="Recipient, subject, hotel or booking…"
              className="pl-9"
            />
          </div>
        </label>
        <label className="flex w-40 flex-col gap-1.5">
          <span className="text-[0.65rem] font-medium uppercase tracking-[0.12em] text-slate-500">
            Status
          </span>
          <select name="status" defaultValue={status}>
            <option value="">All statuses</option>
            {STATUSES.map((value) => (
              <option key={value} value={value}>
                {value[0] + value.slice(1).toLowerCase()}
              </option>
            ))}
          </select>
        </label>
        <button type="submit" className="p-btn p-btn-primary">
          Filter
        </button>
        <Link href="/platform/notifications" className="p-btn">
          Reset
        </Link>
      </form>

      <Panel>
        <PanelHeader
          title={`${filtered.length} message${filtered.length === 1 ? "" : "s"}`}
          description="Newest first. Delivery failures are recorded here and never block a booking or payment."
        />
        {filtered.length === 0 ? (
          <div className="p-5">
            <EmptyState
              title="No notifications match"
              description="Try a different search term or delivery status."
            />
          </div>
        ) : (
          <ul className="divide-y divide-white/[0.06]">
            {filtered.map((notification) => (
              <li
                key={notification.id}
                className="flex flex-wrap items-start gap-3 px-5 py-3.5"
              >
                <span className="mt-0.5 flex size-8 shrink-0 items-center justify-center rounded-lg border border-white/[0.08] bg-white/[0.03] text-cyan-400">
                  <Bell className="size-4" />
                </span>
                <div className="min-w-0 flex-1">
                  <p className="text-xs font-medium text-slate-200">
                    {notification.subject ?? "(no subject)"}
                  </p>
                  <p className="mt-0.5 break-all text-[0.68rem] text-slate-500">
                    {notification.recipient}
                    {" · "}
                    {notification.hotel ? (
                      <Link
                        href={`/platform/hotels/${notification.hotel.id}`}
                        className="text-slate-400 hover:text-cyan-300"
                      >
                        {notification.hotel.name}
                      </Link>
                    ) : notification.organization ? (
                      <Link
                        href={`/platform/organizations/${notification.organization.id}`}
                        className="text-slate-400 hover:text-cyan-300"
                      >
                        {notification.organization.name}
                      </Link>
                    ) : (
                      "Platform"
                    )}
                    {notification.booking ? ` · ${notification.booking.bookingReference}` : ""}
                  </p>
                  {notification.error && (
                    <p className="mt-1 break-words text-[0.65rem] text-red-300">
                      {notification.error}
                    </p>
                  )}
                </div>
                <div className="flex shrink-0 items-center gap-3">
                  <StatusPill status={notification.status} />
                  <span className="text-[0.65rem] text-slate-500">
                    {formatDateTime(notification.createdAt)}
                  </span>
                </div>
              </li>
            ))}
          </ul>
        )}
      </Panel>
    </div>
  );
}
