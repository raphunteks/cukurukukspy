import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";

export const dynamic = "force-dynamic";
export const maxDuration = 60;

const MAX_BYTES = 3_500_000; // Safe margin below Vercel 4.5 MB body limit

const ObfuscateSchema = z.object({
  code: z.string().min(1, "Script Lua/Luau tidak boleh kosong"),
  preset: z
    .enum(["vm_3blob_32", "luau_lite", "roblox_vm", "medium", "minify"])
    .default("vm_3blob_32"),
  filename: z.string().max(120).optional(),
});

export async function POST(req: NextRequest) {
  const vpsUrl = (process.env.OBF_VPS_URL || "").trim().replace(/\/+$/, "");
  const apiKey = (process.env.OBF_API_KEY || "").trim();

  if (!vpsUrl) {
    return NextResponse.json(
      {
        ok: false,
        error:
          "OBF_VPS_URL belum diset di Vercel Environment Variables. Tambahkan OBF_VPS_URL & OBF_API_KEY lalu redeploy.",
      },
      { status: 503 }
    );
  }

  let body: unknown;
  try {
    body = await req.json();
  } catch {
    return NextResponse.json(
      { ok: false, error: "Payload JSON tidak valid." },
      { status: 400 }
    );
  }

  const parsed = ObfuscateSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      {
        ok: false,
        error: parsed.error.issues[0]?.message || "Parameter tidak valid.",
      },
      { status: 400 }
    );
  }

  const { code, preset, filename } = parsed.data;
  const originalBytes = Buffer.byteLength(code, "utf8");
  if (originalBytes > MAX_BYTES) {
    return NextResponse.json(
      {
        ok: false,
        error: `Ukuran file terlalu besar (${(originalBytes / 1024 / 1024).toFixed(2)} MB). Maksimal 3.5 MB.`,
      },
      { status: 413 }
    );
  }

  const targetEndpoint = vpsUrl.endsWith("/obfuscate")
    ? vpsUrl
    : `${vpsUrl}/obfuscate`;

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 55_000);
  const startedAt = Date.now();

  try {
    const res = await fetch(targetEndpoint, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        ...(apiKey ? { "x-api-key": apiKey } : {}),
      },
      body: JSON.stringify({ code, preset, filename }),
      signal: controller.signal,
      cache: "no-store",
    });

    const data = (await res.json().catch(() => null)) as {
      ok?: boolean;
      code?: string;
      error?: string;
      luauVerified?: boolean;
      durationMs?: number;
      seed?: number;
    } | null;

    if (!res.ok || !data?.ok || typeof data.code !== "string") {
      return NextResponse.json(
        {
          ok: false,
          error:
            data?.error ||
            `VPS Obfuscator mengembalikan HTTP ${res.status}. Pastikan service VPS aktif & OBF_API_KEY cocok.`,
        },
        { status: res.status >= 400 && res.status < 600 ? res.status : 502 }
      );
    }

    const obfuscatedBytes = Buffer.byteLength(data.code, "utf8");
    return NextResponse.json({
      ok: true,
      code: data.code,
      preset,
      originalBytes,
      obfuscatedBytes,
      durationMs: data.durationMs ?? Date.now() - startedAt,
      luauVerified: Boolean(data.luauVerified),
      seed: data.seed,
    });
  } catch (err) {
    const msg =
      err instanceof Error && err.name === "AbortError"
        ? "Timeout 55 detik: VPS Obfuscator terlalu lama merespons."
        : `Gagal terhubung ke VPS Obfuscator (${err instanceof Error ? err.message : "network error"}).`;
    return NextResponse.json({ ok: false, error: msg }, { status: 502 });
  } finally {
    clearTimeout(timeout);
  }
}
