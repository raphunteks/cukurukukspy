import { NextRequest, NextResponse } from "next/server";
import { clearAllEntries, listEntries } from "@/lib/store";

export const dynamic = "force-dynamic";

export async function GET(req: NextRequest) {
  const entries = await listEntries();
  const { searchParams } = new URL(req.url);
  const mapFilter = searchParams.get("map");
  const typeFilter = searchParams.get("type");
  const q = (searchParams.get("q") ?? "").trim().toLowerCase();

  const filtered = entries.filter((entry) => {
    if (mapFilter && mapFilter !== "ALL" && entry.mapName !== mapFilter) return false;
    if (typeFilter && typeFilter !== "ALL" && entry.entryType !== typeFilter) return false;
    if (q) {
      const hay = `${entry.title} ${entry.mapName} ${entry.path} ${entry.caller} ${entry.method}`.toLowerCase();
      if (!hay.includes(q)) return false;
    }
    return true;
  });

  return NextResponse.json({
    ok: true,
    total: entries.length,
    count: filtered.length,
    entries: filtered,
  });
}

export async function DELETE() {
  await clearAllEntries();
  return NextResponse.json({ ok: true });
}
