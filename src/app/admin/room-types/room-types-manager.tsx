"use client";

import { useState } from "react";
import { Plus, Trash2 } from "lucide-react";
import {
  Card,
  CardBody,
  CardHeader,
  Field,
  InlineError,
  PageHeader,
  StatusBadge,
  TableShell,
} from "@/components/admin/ui";
import { Button } from "@/components/ui/button";

/**
 * Room type CRUD (P7): the accommodation categories the public site sells and
 * the availability engine allocates. Amenity links are edited alongside.
 */

export type RoomTypeImage = {
  id: string;
  url: string;
  altText: string | null;
};

export type RoomTypeRow = {
  id: string;
  name: string;
  slug: string;
  description: string | null;
  maxAdults: number;
  maxChildren: number;
  basePrice: string;
  status: "ACTIVE" | "INACTIVE";
  roomCount: number;
  images: RoomTypeImage[];
  amenities: Array<{ id: string; name: string }>;
};

export type AmenityOption = { id: string; name: string };

const ERROR_MESSAGES: Record<string, string> = {
  conflict: "A room type with that name or slug already exists.",
  in_use: "This type still has rooms — reassign them first, or mark it inactive.",
  not_found: "Room type not found.",
  invalid_body: "Please check the form values.",
  internal: "Something went wrong.",
};

function messageFor(error: string | undefined) {
  return (error && ERROR_MESSAGES[error]) || ERROR_MESSAGES.internal;
}

/** Service messages are lowercase fragments; show them as a sentence. */
function normalizeMessage(body: { message?: string } | null) {
  const message = body?.message?.trim();
  if (!message) return null;
  const sentence = message.charAt(0).toUpperCase() + message.slice(1);
  return sentence.endsWith(".") ? sentence : `${sentence}.`;
}

const IMAGE_ERROR_MESSAGES: Record<string, string> = {
  file_required: "Choose an image file first.",
  file_too_large: "That image is larger than 5 MB. Please choose a smaller file.",
  file_type_not_allowed: "Use a JPEG, PNG, WebP or AVIF image.",
  invalid_body: "That file does not look like a valid image.",
  not_found: "Room type or photo not found.",
  internal: "Upload failed. Please try again.",
};

function imageMessageFor(error: string | undefined) {
  return (error && IMAGE_ERROR_MESSAGES[error]) || IMAGE_ERROR_MESSAGES.internal;
}

const EMPTY = {
  name: "",
  slug: "",
  description: "",
  maxAdults: "2",
  maxChildren: "0",
  basePrice: "",
  status: "ACTIVE",
};

export function RoomTypesManager({
  roomTypes,
  amenities,
}: {
  roomTypes: RoomTypeRow[];
  amenities: AmenityOption[];
}) {
  const [form, setForm] = useState(EMPTY);
  const [amenityIds, setAmenityIds] = useState<string[]>([]);
  const [editing, setEditing] = useState<RoomTypeRow | null>(null);
  const [creating, setCreating] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [imageBusy, setImageBusy] = useState(false);
  const [imageError, setImageError] = useState<string | null>(null);

  const openEdit = (row: RoomTypeRow) => {
    setCreating(false);
    setEditing(row);
    setForm({
      name: row.name,
      slug: row.slug,
      description: row.description ?? "",
      maxAdults: String(row.maxAdults),
      maxChildren: String(row.maxChildren),
      basePrice: row.basePrice,
      status: row.status,
    });
    setAmenityIds(row.amenities.map((amenity) => amenity.id));
    setError(null);
    setImageError(null);
  };

  const openCreate = () => {
    setCreating(true);
    setEditing(null);
    setForm(EMPTY);
    setAmenityIds([]);
    setError(null);
    setImageError(null);
  };

  const toggleAmenity = (id: string) => {
    setAmenityIds((current) =>
      current.includes(id) ? current.filter((value) => value !== id) : [...current, id],
    );
  };

  const save = async () => {
    if (busy) return;
    if (!form.name.trim()) {
      setError("Enter a room type name.");
      return;
    }
    if (!form.slug.trim()) {
      setError("Enter a URL slug, e.g. deluxe-king.");
      return;
    }
    if (!form.basePrice.trim()) {
      setError("Enter a base price per night.");
      return;
    }
    setBusy(true);
    setError(null);
    const payload = {
      name: form.name.trim(),
      slug: form.slug.trim(),
      description: form.description.trim() || null,
      maxAdults: Number(form.maxAdults),
      maxChildren: Number(form.maxChildren),
      basePrice: form.basePrice.trim(),
      status: form.status,
      amenityIds,
    };
    try {
      const response = await fetch(
        editing ? `/api/admin/room-types/${editing.id}` : "/api/admin/room-types",
        {
          method: editing ? "PATCH" : "POST",
          headers: { "content-type": "application/json" },
          body: JSON.stringify(payload),
        },
      );
      if (!response.ok) {
        const body = (await response.json().catch(() => ({}))) as {
          error?: string;
          message?: string;
        };
        // The service's conflict message explains *which* field clashed (name
        // vs slug, or another property's slug), so prefer it when present.
        setError(normalizeMessage(body) ?? messageFor(body.error));
        return;
      }
      window.location.reload();
    } catch {
      setError(ERROR_MESSAGES.internal);
    } finally {
      setBusy(false);
    }
  };

  const remove = async (row: RoomTypeRow) => {
    if (!window.confirm(`Delete room type "${row.name}"?`)) return;
    setBusy(true);
    setError(null);
    try {
      const response = await fetch(`/api/admin/room-types/${row.id}`, { method: "DELETE" });
      if (!response.ok) {
        const body = (await response.json().catch(() => ({}))) as { error?: string };
        setError(messageFor(body.error));
        return;
      }
      window.location.reload();
    } catch {
      setError(ERROR_MESSAGES.internal);
    } finally {
      setBusy(false);
    }
  };

  const uploadImages = async (files: FileList | null) => {
    if (!editing || !files || files.length === 0) return;
    setImageBusy(true);
    setImageError(null);
    const added: RoomTypeImage[] = [];
    try {
      for (const file of Array.from(files)) {
        const body = new FormData();
        body.set("file", file);
        const response = await fetch(`/api/admin/room-types/${editing.id}/images`, {
          method: "POST",
          body,
        });
        const data = (await response.json().catch(() => null)) as
          | { image?: RoomTypeImage; error?: string }
          | null;
        if (!response.ok || !data?.image) {
          setImageError(imageMessageFor(data?.error));
          break;
        }
        added.push(data.image);
      }
      if (added.length > 0) {
        setEditing((current) =>
          current ? { ...current, images: [...current.images, ...added] } : current,
        );
      }
    } catch {
      setImageError(IMAGE_ERROR_MESSAGES.internal);
    } finally {
      setImageBusy(false);
    }
  };

  const removeImage = async (image: RoomTypeImage) => {
    if (!editing) return;
    if (!window.confirm("Remove this photo from the room type?")) return;
    setImageBusy(true);
    setImageError(null);
    try {
      const response = await fetch(
        `/api/admin/room-types/${editing.id}/images/${image.id}`,
        { method: "DELETE" },
      );
      const data = (await response.json().catch(() => null)) as { error?: string } | null;
      if (!response.ok) {
        setImageError(imageMessageFor(data?.error));
        return;
      }
      setEditing((current) =>
        current
          ? { ...current, images: current.images.filter((row) => row.id !== image.id) }
          : current,
      );
    } catch {
      setImageError(IMAGE_ERROR_MESSAGES.internal);
    } finally {
      setImageBusy(false);
    }
  };

  return (
    <div className="space-y-5">
      <PageHeader
        title="Room types"
        description="The categories the public site sells. Each type carries its own capacity, base rate and amenities."
        actions={
          <Button type="button" onClick={openCreate} size="sm">
            <Plus /> New room type
          </Button>
        }
      />

      <InlineError>{error}</InlineError>

      {(creating || editing) && (
        <Card>
          <CardHeader
            title={editing ? `Edit ${editing.name}` : "New room type"}
            description="The slug drives the public room page URL; the base rate is the fallback when no dated rate covers a night."
          />
          <CardBody className="space-y-4">
            <div className="flex flex-wrap gap-3">
              <Field label="Name" required className="w-48">
                <input
                  value={form.name}
                  onChange={(e) => setForm({ ...form, name: e.target.value })}
                />
              </Field>
              <Field label="Slug" required className="w-44">
                <input
                  value={form.slug}
                  placeholder="deluxe-king"
                  onChange={(e) => setForm({ ...form, slug: e.target.value })}
                />
              </Field>
              <Field label="Max adults" className="w-24">
                <input
                  value={form.maxAdults}
                  onChange={(e) => setForm({ ...form, maxAdults: e.target.value })}
                />
              </Field>
              <Field label="Max children" className="w-28">
                <input
                  value={form.maxChildren}
                  onChange={(e) => setForm({ ...form, maxChildren: e.target.value })}
                />
              </Field>
              <Field label="Base price / night" required className="w-32">
                <input
                  value={form.basePrice}
                  placeholder="450.00"
                  onChange={(e) => setForm({ ...form, basePrice: e.target.value })}
                />
              </Field>
              <Field label="Status">
                <select
                  value={form.status}
                  onChange={(e) => setForm({ ...form, status: e.target.value })}
                >
                  <option value="ACTIVE">Active</option>
                  <option value="INACTIVE">Inactive</option>
                </select>
              </Field>
            </div>
            <Field label="Description">
              <textarea
                rows={3}
                value={form.description}
                onChange={(e) => setForm({ ...form, description: e.target.value })}
              />
            </Field>
            <div className="space-y-2">
              <p className="text-xs font-medium text-muted-foreground">Amenities</p>
              <div className="flex flex-wrap gap-2">
                {amenities.map((amenity) => {
                  const checked = amenityIds.includes(amenity.id);
                  return (
                    <label
                      key={amenity.id}
                      className={`inline-flex cursor-pointer items-center gap-2 rounded-full border px-3 py-1.5 text-xs font-medium transition-colors ${
                        checked
                          ? "border-primary/30 bg-primary/10 text-primary"
                          : "border-[var(--admin-line)] bg-card text-muted-foreground hover:bg-muted"
                      }`}
                    >
                      <input
                        type="checkbox"
                        className="sr-only"
                        checked={checked}
                        onChange={() => toggleAmenity(amenity.id)}
                      />
                      {amenity.name}
                    </label>
                  );
                })}
                {amenities.length === 0 && (
                  <p className="text-xs text-muted-foreground">
                    No amenities defined yet — add them from the amenities catalog.
                  </p>
                )}
              </div>
            </div>
            <div className="space-y-3 border-t border-[var(--admin-line)] pt-4">
              <div className="flex flex-wrap items-start justify-between gap-3">
                <div>
                  <p className="text-xs font-medium text-muted-foreground">Photos</p>
                  <p className="text-[11px] leading-5 text-muted-foreground">
                    Shared by every room of this type and shown on the public site. JPEG, PNG,
                    WebP or AVIF, up to 5 MB each.
                  </p>
                </div>
                {editing && (
                  <label
                    className={`inline-flex h-8 cursor-pointer items-center gap-1.5 rounded-md bg-primary px-3 text-xs font-medium text-primary-foreground shadow-sm hover:bg-primary/90 ${
                      imageBusy ? "pointer-events-none opacity-50" : ""
                    }`}
                  >
                    <Plus size={14} />
                    {imageBusy ? "Uploading…" : "Add photos"}
                    <input
                      type="file"
                      accept="image/jpeg,image/png,image/webp,image/avif"
                      multiple
                      className="sr-only"
                      disabled={imageBusy}
                      onChange={(event) => {
                        void uploadImages(event.target.files);
                        event.target.value = "";
                      }}
                    />
                  </label>
                )}
              </div>

              {imageError && (
                <p className="text-xs text-red-600" role="alert">
                  {imageError}
                </p>
              )}

              {editing ? (
                editing.images.length > 0 ? (
                  <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4">
                    {editing.images.map((image) => (
                      <figure
                        key={image.id}
                        className="group relative overflow-hidden rounded-lg border border-[var(--admin-line)] bg-muted"
                      >
                        <img
                          src={image.url}
                          alt={image.altText ?? `${editing.name} photo`}
                          className="aspect-[4/3] w-full object-cover"
                        />
                        <button
                          type="button"
                          onClick={() => void removeImage(image)}
                          disabled={imageBusy}
                          aria-label="Remove photo"
                          title="Remove photo"
                          className="absolute right-1.5 top-1.5 inline-flex h-7 w-7 items-center justify-center rounded-full bg-black/60 text-white opacity-0 transition-opacity hover:bg-red-600 focus:opacity-100 group-hover:opacity-100 disabled:opacity-50"
                        >
                          <Trash2 size={13} />
                        </button>
                      </figure>
                    ))}
                  </div>
                ) : (
                  <p className="text-xs text-muted-foreground">
                    No photos yet — add the first one above.
                  </p>
                )
              ) : (
                <p className="text-xs text-muted-foreground">
                  Save the room type first, then add photos.
                </p>
              )}
            </div>
            <div className="flex gap-2">
              <Button
                type="button"
                onClick={save}
                disabled={busy}
                size="sm"
              >
                {busy ? "Saving…" : "Save room type"}
              </Button>
              <Button
                type="button"
                onClick={() => {
                  setEditing(null);
                  setCreating(false);
                  setForm({ ...EMPTY, name: "", slug: "" });
                  setAmenityIds([]);
                  setError(null);
                  setImageError(null);
                }}
                variant="outline"
                size="sm"
              >
                Clear
              </Button>
            </div>
          </CardBody>
        </Card>
      )}

      <TableShell>
        <thead>
          <tr>
            <th>Name</th>
            <th>Slug</th>
            <th>Capacity</th>
            <th className="text-right">Base price</th>
            <th className="text-right">Rooms</th>
            <th className="text-right">Photos</th>
            <th>Amenities</th>
            <th>Status</th>
            <th className="text-right">Actions</th>
          </tr>
        </thead>
        <tbody>
          {roomTypes.length === 0 && (
            <tr>
              <td colSpan={9} className="admin-empty-row">
                No room types yet — create the first category to start adding rooms.
              </td>
            </tr>
          )}
          {roomTypes.map((row) => (
            <tr key={row.id}>
              <td className="admin-cell-strong">{row.name}</td>
              <td>
                <span className="admin-mono text-muted-foreground">{row.slug}</span>
              </td>
              <td className="whitespace-nowrap">
                {row.maxAdults}A / {row.maxChildren}C
              </td>
              <td className="text-right tabular-nums">{row.basePrice}</td>
              <td className="text-right tabular-nums">{row.roomCount}</td>
              <td className="text-right tabular-nums">{row.images.length}</td>
              <td className="admin-cell-muted max-w-64">
                {row.amenities.map((amenity) => amenity.name).join(", ") || "—"}
              </td>
              <td>
                <StatusBadge
                  status={row.status}
                  label={row.status === "ACTIVE" ? "Active" : "Inactive"}
                />
              </td>
              <td>
                <div className="flex justify-end gap-2">
                  <Button
                    type="button"
                    onClick={() => openEdit(row)}
                    disabled={busy}
                    variant="outline"
                    size="sm"
                  >
                    Edit
                  </Button>
                  <Button
                    type="button"
                    onClick={() => remove(row)}
                    disabled={busy}
                    variant="outline"
                    size="sm"
                    className="text-red-700 hover:bg-red-50 hover:text-red-800"
                  >
                    Delete
                  </Button>
                </div>
              </td>
            </tr>
          ))}
        </tbody>
      </TableShell>
    </div>
  );
}
