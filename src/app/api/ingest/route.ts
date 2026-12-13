import { NextRequest, NextResponse } from "next/server";
import crypto from "node:crypto";
import { IngestPayloadSchema, type CaptureEntry } from "@/lib/types";
import { addEntry } from "@/lib/store";

export const dynamic = "force-dynamic";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, x-api-key",
};

export async function OPTIONS() {
  return new NextResponse(null, { status: 204, headers: CORS_HEADERS });
}

export async function POST(req: NextRequest) {
  try {
    const requiredSecret = process.env.INGEST_SECRET;
    if (requiredSecret && requiredSecret.length > 0) {
      const provided = req.headers.get("x-api-key") ?? "";
      if (provided !== requiredSecret) {
        return NextResponse.json(
          { ok: false, error: "Unauthorized" },
          { status: 401, headers: CORS_HEADERS }
        );
      }
    }

    const body = await req.json();
    const parsed = IngestPayloadSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { ok: false, error: "Invalid payload", details: parsed.error.flatten() },
        { status: 400, headers: CORS_HEADERS }
      );
    }

    const data = parsed.data;
    const rawTs = data.timestamp;
    const createdAt =
      typeof rawTs === "number" && rawTs > 0
        ? rawTs < 10_000_000_000
          ? rawTs * 1000
          : rawTs
        : Date.now();

    const entry: CaptureEntry = {
      id: crypto.randomUUID(),
      mapName: data.mapName,
      placeId: data.placeId,
      entryType: data.entryType,
      title: data.title,
      path: data.path,
      caller: data.caller,
      method: data.method,
      direction: data.direction,
      code: data.code,
      returnValue: data.returnValue,
      createdAt,
      lineCount: data.code.split("\n").length,
      byteSize: Buffer.byteLength(data.code, "utf8"),
    };

    await addEntry(entry);

    return NextResponse.json(
      { ok: true, id: entry.id, entry },
      { status: 201, headers: CORS_HEADERS }
    );
  } catch (err) {
    return NextResponse.json(
      { ok: false, error: err instanceof Error ? err.message : "Ingest failed" },
      { status: 500, headers: CORS_HEADERS }
    );
  }
}
