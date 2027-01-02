"use client";

import React, { useEffect, useRef, useState } from "react";
import {
  AlertTriangle,
  Check,
  CheckCircle2,
  Copy,
  Download,
  FileUp,
  Loader2,
  Shield,
  Sparkles,
  Trash2,
} from "lucide-react";
import { formatBytes } from "@/lib/format";

export type ObfPreset = "vm_3blob_32" | "luau_lite" | "roblox_vm" | "medium" | "minify";

interface PresetMeta {
  id: ObfPreset;
  name: string;
  badge: string;
  desc: string;
}

const PRESETS: PresetMeta[] = [
  {
    id: "vm_3blob_32",
    name: "VM 3-Blob Base64 + 32-Bit",
    badge: "REKOMENDASI",
    desc: "Prometheus Register VM + bytecode terenkripsi di 3 blob Base64 alfabet acak + interpreter 32-bit bit32 & checksum anti-tamper.",
  },
  {
    id: "luau_lite",
    name: "Luau Safe Lite (VM)",
    badge: "RINGAN",
    desc: "Register VM + Random Seed + EncryptStrings + Shuffled ConstantArray (ringan & cepat di Delta/Mobile, 0 bloat).",
  },
  {
    id: "roblox_vm",
    name: "Roblox VM + AntiTamper",
    badge: "KUAT",
    desc: "Semua fitur Luau Safe Lite + AntiTamper (UseDebug=false) untuk proteksi ekstra terhadap modifikasi.",
  },
  {
    id: "medium",
    name: "Medium VM + CFF",
    badge: "BERAT",
    desc: "Register VM + EncryptStrings + AntiTamper + Control Flow Flattening (ukuran file lebih besar).",
  },
  {
    id: "minify",
    name: "Minify + Rename",
    badge: "SUPER RINGAN",
    desc: "Kompres ukuran & acak semua nama variabel tanpa VM overhead (tercepat saat dieksekusi).",
  },
];

interface ObfResult {
  code: string;
  originalBytes: number;
  obfuscatedBytes: number;
  durationMs: number;
  luauVerified: boolean;
  preset: ObfPreset;
  seed?: number;
}

interface Props {
  initialCode?: string;
  initialFilename?: string;
}

const MAX_UPLOAD_BYTES = 3_500_000;

export default function ObfuscatorPanel({
  initialCode = "",
  initialFilename = "script.lua",
}: Props) {
  const [code, setCode] = useState(initialCode);
  const [filename, setFilename] = useState(initialFilename);
  const [preset, setPreset] = useState<ObfPreset>("vm_3blob_32");
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<ObfResult | null>(null);
  const [copied, setCopied] = useState(false);
  const [dragOver, setDragOver] = useState(false);
  const fileInputRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    if (initialCode) {
      setCode(initialCode);
      setFilename(initialFilename || "script.lua");
      setResult(null);
      setError(null);
    }
  }, [initialCode, initialFilename]);

  const loadFile = async (file: File) => {
    setError(null);
    if (file.size > MAX_UPLOAD_BYTES) {
      setError(
        `Ukuran file ${formatBytes(file.size)} melebihi batas 3.5 MB.`
      );
      return;
    }
    const text = await file.text();
    setCode(text);
    setFilename(file.name || "script.lua");
    setResult(null);
  };

  const handleFileChange = (ev: React.ChangeEvent<HTMLInputElement>) => {
    const f = ev.target.files?.[0];
    if (f) void loadFile(f);
    ev.target.value = "";
  };

  const handleDrop = (ev: React.DragEvent<HTMLDivElement>) => {
    ev.preventDefault();
    setDragOver(false);
    const f = ev.dataTransfer.files?.[0];
    if (f) void loadFile(f);
  };

  const handleObfuscate = async () => {
    if (!code.trim()) {
      setError("Upload file .lua / .luau atau paste kode terlebih dahulu.");
      return;
    }
    setIsLoading(true);
    setError(null);
    setResult(null);

    try {
      const res = await fetch("/api/obfuscate", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ code, preset, filename }),
      });
      const json = (await res.json()) as {
        ok?: boolean;
        code?: string;
        error?: string;
        originalBytes?: number;
        obfuscatedBytes?: number;
        durationMs?: number;
        luauVerified?: boolean;
        preset?: ObfPreset;
        seed?: number;
      };

      if (!res.ok || !json.ok || typeof json.code !== "string") {
        setError(json.error || `Gagal obfuscate (HTTP ${res.status}).`);
        return;
      }

      setResult({
        code: json.code,
        originalBytes: json.originalBytes ?? new Blob([code]).size,
        obfuscatedBytes: json.obfuscatedBytes ?? new Blob([json.code]).size,
        durationMs: json.durationMs ?? 0,
        luauVerified: Boolean(json.luauVerified),
        preset: json.preset ?? preset,
        seed: json.seed,
      });
    } catch (err) {
      setError(
        err instanceof Error
          ? `Network error: ${err.message}`
          : "Gagal menghubungi API /api/obfuscate."
      );
    } finally {
      setIsLoading(false);
    }
  };

  const handleCopy = async () => {
    if (!result?.code) return;
    try {
      await navigator.clipboard.writeText(result.code);
    } catch {
      const ta = document.createElement("textarea");
      ta.value = result.code;
      ta.style.position = "fixed";
      ta.style.opacity = "0";
      document.body.appendChild(ta);
      ta.select();
      document.execCommand("copy");
      document.body.removeChild(ta);
    }
    setCopied(true);
    setTimeout(() => setCopied(false), 1600);
  };

  const handleDownload = () => {
    if (!result?.code) return;
    const base = filename.replace(/\.(luau|lua|txt)$/i, "") || "script";
    const blob = new Blob([result.code], { type: "text/plain;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `${base}_OBF.lua`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const inputBytes = new Blob([code]).size;

  return (
    <div className="mx-auto w-full max-w-[1600px] flex-1 px-3 sm:px-6 py-4 sm:py-6">
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 sm:gap-6">
        {/* Left: Upload + Editor + Presets */}
        <section className="flex flex-col gap-4 rounded-2xl border border-[var(--border)] bg-[var(--surface)] p-4 sm:p-5">
          <div className="flex items-center justify-between gap-2">
            <div>
              <div className="flex items-center gap-2">
                <Shield className="h-5 w-5 text-[var(--accent)]" />
                <h2 className="font-display text-lg font-extrabold text-[var(--ink)]">
                  LUAU / LUA VM OBFUSCATOR
                </h2>
              </div>
              <p className="mt-0.5 text-xs text-[var(--ink-muted)]">
                Upload `.lua` / `.luau` → diproses langsung oleh VPS Prometheus VM + verifikasi `luau-compile`.
              </p>
            </div>
            {code && (
              <button
                type="button"
                onClick={() => {
                  setCode("");
                  setResult(null);
                  setError(null);
                }}
                className="min-h-[38px] inline-flex items-center gap-1.5 rounded-xl border border-[var(--border)] bg-[var(--surface-code)] px-3 text-xs font-semibold text-[var(--ink-muted)] hover:border-[var(--danger)] hover:text-[var(--danger)]"
              >
                <Trash2 className="h-3.5 w-3.5" />
                Clear
              </button>
            )}
          </div>

          {/* Drag & Drop File Upload */}
          <div
            onDragOver={(e) => {
              e.preventDefault();
              setDragOver(true);
            }}
            onDragLeave={() => setDragOver(false)}
            onDrop={handleDrop}
            onClick={() => fileInputRef.current?.click()}
            className={`cursor-pointer rounded-xl border-2 border-dashed p-4 text-center transition-colors ${
              dragOver
                ? "border-[var(--accent)] bg-[var(--accent-soft)]"
                : "border-[var(--border-strong)] bg-[var(--surface-code)] hover:border-[var(--accent)]"
            }`}
          >
            <input
              ref={fileInputRef}
              type="file"
              accept=".lua,.luau,.txt"
              onChange={handleFileChange}
              className="hidden"
            />
            <FileUp className="mx-auto h-6 w-6 text-[var(--accent)]" />
            <p className="mt-1.5 text-xs font-semibold text-[var(--ink)]">
              Klik atau tarik file <span className="font-mono text-[var(--accent)]">.lua / .luau</span> ke sini
            </p>
            <p className="mt-0.5 font-mono text-[11px] text-[var(--ink-dim)]">
              File aktif: {filename} ({formatBytes(inputBytes)} / maks 3.5 MB)
            </p>
          </div>

          {/* Code Input Textarea */}
          <textarea
            value={code}
            onChange={(e) => setCode(e.target.value)}
            placeholder="-- Paste script Roblox Luau / Lua di sini atau upload file di atas..."
            spellCheck={false}
            className="code-scroll h-56 sm:h-64 w-full resize-y rounded-xl border border-[var(--border)] bg-[var(--surface-code)] p-3 font-mono text-xs text-[var(--ink)] placeholder:text-[var(--ink-dim)] focus:border-[var(--accent)] focus:outline-none"
          />

          {/* Preset Selector */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
            {PRESETS.map((p) => {
              const active = preset === p.id;
              return (
                <button
                  key={p.id}
                  type="button"
                  onClick={() => setPreset(p.id)}
                  className={`rounded-xl border p-3 text-left transition-colors ${
                    active
                      ? "border-[var(--accent)] bg-[var(--accent-soft)]"
                      : "border-[var(--border)] bg-[var(--surface-elevated)] hover:border-[var(--border-strong)]"
                  }`}
                >
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-xs font-bold text-[var(--ink)]">
                      {p.name}
                    </span>
                    <span className="rounded-md bg-[var(--surface-code)] px-1.5 py-0.5 font-mono text-[9px] font-bold text-[var(--accent)]">
                      {p.badge}
                    </span>
                  </div>
                  <p className="mt-1 text-[11px] leading-snug text-[var(--ink-muted)]">
                    {p.desc}
                  </p>
                </button>
              );
            })}
          </div>

          {error && (
            <div className="flex items-start gap-2 rounded-xl border border-[var(--danger)] bg-[oklch(0.24_0.08_22/0.35)] p-3 text-xs text-[var(--ink)]">
              <AlertTriangle className="h-4 w-4 shrink-0 text-[var(--danger)] mt-0.5" />
              <span>{error}</span>
            </div>
          )}

          <button
            type="button"
            disabled={isLoading || !code.trim()}
            onClick={() => void handleObfuscate()}
            className="min-h-[46px] inline-flex items-center justify-center gap-2 rounded-xl bg-[var(--accent)] px-5 text-sm font-extrabold text-[oklch(0.12_0.015_258)] transition-transform active:scale-[0.99] disabled:opacity-50"
          >
            {isLoading ? (
              <>
                <Loader2 className="h-4 w-4 animate-spin" />
                Memproses VM Obfuscation di VPS...
              </>
            ) : (
              <>
                <Sparkles className="h-4 w-4" />
                CONVERT KE OBF SEKARANG
              </>
            )}
          </button>
        </section>

        {/* Right: Output Viewer + Stats + Download */}
        <section className="flex flex-col rounded-2xl border border-[var(--border)] bg-[var(--surface)] overflow-hidden">
          <div className="border-b border-[var(--border)] bg-[var(--surface-elevated)] p-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div>
                <h3 className="font-display text-base font-extrabold text-[var(--ink)]">
                  OUTPUT OBFUSCATED (.LUA)
                </h3>
                <p className="font-mono text-[11px] text-[var(--ink-muted)]">
                  {result
                    ? `${formatBytes(result.originalBytes)} → ${formatBytes(result.obfuscatedBytes)} (${(
                        result.obfuscatedBytes / Math.max(1, result.originalBytes)
                      ).toFixed(1)}x) • ${(result.durationMs / 1000).toFixed(1)}s`
                    : "Hasil obfuscation VM akan tampil di sini."}
                </p>
              </div>
              {result?.luauVerified && (
                <span className="inline-flex items-center gap-1 rounded-full border border-[var(--accent)] bg-[var(--accent-soft)] px-2.5 py-1 font-mono text-[10px] font-bold text-[var(--accent)]">
                  <CheckCircle2 className="h-3.5 w-3.5" />
                  LUAU COMPILE OK
                </span>
              )}
            </div>

            {result && (
              <div className="mt-3 flex flex-wrap items-center gap-2">
                <button
                  type="button"
                  onClick={() => void handleCopy()}
                  className="min-h-[42px] flex-1 sm:flex-none inline-flex items-center justify-center gap-2 rounded-xl bg-[var(--accent)] px-4 text-xs font-bold text-[oklch(0.12_0.015_258)]"
                >
                  {copied ? (
                    <>
                      <Check className="h-4 w-4" />
                      Tersalin!
                    </>
                  ) : (
                    <>
                      <Copy className="h-4 w-4" />
                      Copy OBF
                    </>
                  )}
                </button>
                <button
                  type="button"
                  onClick={handleDownload}
                  className="min-h-[42px] flex-1 sm:flex-none inline-flex items-center justify-center gap-2 rounded-xl border border-[var(--border-strong)] bg-[var(--surface)] px-4 text-xs font-bold text-[var(--ink)] hover:border-[var(--accent)]"
                >
                  <Download className="h-4 w-4 text-[var(--accent-amber)]" />
                  Download _OBF.lua
                </button>
              </div>
            )}
          </div>

          <div className="code-scroll flex-1 overflow-auto bg-[var(--surface-code)] p-4 font-mono text-xs text-[var(--ink-muted)] min-h-[360px] max-h-[620px]">
            {result ? (
              <pre className="whitespace-pre-wrap break-all text-[11px] leading-relaxed text-[var(--ink)]">
                {result.code.length > 60_000
                  ? `${result.code.slice(0, 60_000)}\n\n-- [... preview dipotong di 60 KB agar browser ringan; klik Copy OBF atau Download _OBF.lua untuk file penuh (${formatBytes(result.obfuscatedBytes)}) ...]`
                  : result.code}
              </pre>
            ) : (
              <div className="flex h-full min-h-[320px] flex-col items-center justify-center text-center text-[var(--ink-dim)]">
                <Shield className="h-10 w-10 opacity-40" />
                <p className="mt-3 text-xs font-semibold text-[var(--ink-muted)]">
                  Belum ada output obfuscation
                </p>
                <p className="mt-1 max-w-sm text-[11px]">
                  Pilih preset <b>Luau Safe Lite (VM)</b> untuk hasil ringan, unik per build (random seed), dan 100% kompatibel dengan executor Roblox.
                </p>
              </div>
            )}
          </div>
        </section>
      </div>
    </div>
  );
}
