import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

/** Lightweight connectivity probe used by the Flutter connection settings. */
export async function GET() {
  try {
    await prisma.$queryRaw`SELECT 1`;
    return NextResponse.json({
      ok: true,
      app: "santo-hotel",
      api: "mobile-v1",
      time: new Date().toISOString(),
    });
  } catch {
    return NextResponse.json({ ok: false, error: "database_unavailable" }, { status: 503 });
  }
}
