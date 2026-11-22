import { NextResponse } from "next/server";
import { guardApi, guardTenantHotel } from "@/server/auth/api";
import { hotelOfRoomType } from "@/server/auth/tenancy";
import { AppRole, Permissions } from "@/server/auth/roles";
import { deleteRoomTypeImage, isUuid } from "@/server/console/room-images";
import { consoleErrorResponse } from "@/server/console/errors";

type Params = { params: Promise<{ id: string; imageId: string }> };

/** Remove one photo from a room type and audit the deletion. */
export async function DELETE(_request: Request, { params }: Params) {
  const auth = await guardApi({
    route: "/api/admin/room-types/[id]/images/[imageId]",
    roles: [AppRole.STAFF, AppRole.ADMIN],
    permission: Permissions.MANAGE_ROOMS,
  });
  if (auth instanceof NextResponse) return auth;

  const { id, imageId } = await params;
  if (!isUuid(id) || !isUuid(imageId)) {
    return NextResponse.json({ error: "not_found" }, { status: 404 });
  }

  const tenant = await guardTenantHotel(auth, Permissions.MANAGE_ROOMS, () =>
    hotelOfRoomType(id),
  );
  if (tenant instanceof NextResponse) return tenant;

  try {
    return NextResponse.json(
      await deleteRoomTypeImage(tenant.hotelId, id, imageId, { userId: auth.userId! }),
    );
  } catch (error) {
    return consoleErrorResponse(error);
  }
}
