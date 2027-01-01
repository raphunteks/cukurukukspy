"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import {
  Check,
  Code2,
  Copy,
  Download,
  FileCode2,
  Link2,
  MapPin,
  Radio,
  RefreshCw,
  Search,
  Shield,
  Trash2,
  WrapText,
  X,
  Activity,
} from "lucide-react";
import type { CaptureEntry, EntryType } from "@/lib/types";
import ObfuscatorPanel from "@/components/ObfuscatorPanel";
import {
  formatBytes,
  formatFullTimestamp,
  formatTime,
  groupByDay,
} from "@/lib/format";

interface Props {
  initialEntries: CaptureEntry[];
}

const SPRING_FAST = { type: "spring" as const, stiffness: 420, damping: 34 };

const TYPE_META: Record<
  EntryType,
  { label: string; bg: string; text: string; dot: string }
> = {
  decompile: {
    label: "DECOMPILE",
    bg: "var(--accent-amber-soft)",
    text: "var(--accent-amber)",
    dot: "var(--accent-amber)",
  },
  remote: {
    label: "REMOTE",
    bg: "var(--accent-soft)",
    text: "var(--accent)",
    dot: "var(--accent)",
  },
  state: {
    label: "STATE",
    bg: "var(--accent-violet-soft)",
    text: "var(--accent-violet)",
    dot: "var(--accent-violet)",
  },
};

export default function DashboardClient({ initialEntries }: Props) {
  const [entries, setEntries] = useState<CaptureEntry[]>(initialEntries);
  const [selectedId, setSelectedId] = useState<string | null>(
    initialEntries[0]?.id ?? null
  );
  const [mobileSheetOpen, setMobileSheetOpen] = useState(false);
  const [selectedMap, setSelectedMap] = useState<string>("ALL");
  const [selectedType, setSelectedType] = useState<string>("ALL");
  const [query, setQuery] = useState("");
  const [copiedId, setCopiedId] = useState<string | null>(null);
  const [wrapLines, setWrapLines] = useState(false);
  const [isLive, setIsLive] = useState(true);
  const [isSyncing, setIsSyncing] = useState(false);
  const [lastSyncedAt, setLastSyncedAt] = useState<number | null>(null);
  const [connectOpen, setConnectOpen] = useState(false);
  const [originUrl, setOriginUrl] = useState("https://your-app.vercel.app");
  const [activeView, setActiveView] = useState<"inspector" | "obfuscator">("inspector");
  const [obfSeedCode, setObfSeedCode] = useState("");
  const [obfSeedName, setObfSeedName] = useState("script.lua");

  useEffect(() => {
    if (typeof window !== "undefined") {
      setOriginUrl(window.location.origin);
    }
  }, []);

  const fetchEntries = useCallback(async () => {
    setIsSyncing(true);
    try {
      const res = await fetch("/api/entries", { cache: "no-store" });
      if (!res.ok) return;
      const json = (await res.json()) as { ok: boolean; entries?: CaptureEntry[] };
      if (json.ok && Array.isArray(json.entries)) {
        setEntries(json.entries);
        setLastSyncedAt(Date.now());
      }
    } catch {
      // Keep current state on transient network hiccup
    } finally {
      setIsSyncing(false);
    }
  }, []);

  useEffect(() => {
    if (!isLive) return;
    const timer = setInterval(() => {
      if (document.visibilityState === "visible") {
        void fetchEntries();
      }
    }, 2500);
    return () => clearInterval(timer);
  }, [isLive, fetchEntries]);

  const mapList = useMemo(() => {
    const counts = new Map<string, number>();
    for (const e of entries) {
      counts.set(e.mapName, (counts.get(e.mapName) ?? 0) + 1);
    }
    return Array.from(counts.entries()).sort((a, b) => b[1] - a[1]);
  }, [entries]);

  const filteredEntries = useMemo(() => {
    const q = query.trim().toLowerCase();
    return entries.filter((e) => {
      if (selectedMap !== "ALL" && e.mapName !== selectedMap) return false;
      if (selectedType !== "ALL" && e.entryType !== selectedType) return false;
      if (q) {
        const hay =
          `${e.title} ${e.mapName} ${e.placeId} ${e.path} ${e.caller} ${e.method} ${e.code}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
  }, [entries, selectedMap, selectedType, query]);

  const dayGroups = useMemo(() => groupByDay(filteredEntries), [filteredEntries]);

  const activeEntry = useMemo(() => {
    return (
      filteredEntries.find((e) => e.id === selectedId) ??
      entries.find((e) => e.id === selectedId) ??
      filteredEntries[0] ??
      null
    );
  }, [filteredEntries, entries, selectedId]);

  const copyText = async (text: string, id: string) => {
    try {
      await navigator.clipboard.writeText(text);
    } catch {
      const ta = document.createElement("textarea");
      ta.value = text;
      ta.style.position = "fixed";
      ta.style.opacity = "0";
      document.body.appendChild(ta);
      ta.select();
      document.execCommand("copy");
      document.body.removeChild(ta);
    }
    setCopiedId(id);
    setTimeout(() => setCopiedId((curr) => (curr === id ? null : curr)), 1600);
  };

  const handleDownload = (entry: CaptureEntry) => {
    const safeName = `${entry.mapName}_${entry.title}`.replace(/[^a-zA-Z0-9_-]+/g, "_");
    const blob = new Blob([entry.code], { type: "text/plain;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `${safeName}.lua`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const handleDelete = async (id: string) => {
    setEntries((prev) => prev.filter((e) => e.id !== id));
    if (selectedId === id) {
      setSelectedId(null);
      setMobileSheetOpen(false);
    }
    await fetch(`/api/entries/${encodeURIComponent(id)}`, { method: "DELETE" });
  };

  const handleClearAll = async () => {
    setEntries([]);
    setSelectedId(null);
    setMobileSheetOpen(false);
    await fetch("/api/entries", { method: "DELETE" });
  };

  const connectSnippet = `getgenv().SimpleSpyWebUrl = "${originUrl}"\nloadstring(game:HttpGet("https://raw.githubusercontent.com/raphunteks/cukurukukspy/main/net_diag/init.lua"))()`;

  const codeLines = useMemo(
    () => (activeEntry ? activeEntry.code.split("\n") : []),
    [activeEntry]
  );

  return (
    <div className="min-h-screen flex flex-col">
      {/* Sticky Obsidian Telemetry Header */}
      <header className="sticky top-0 z-30 border-b border-[var(--border)] bg-[oklch(0.13_0.014_258/0.86)] backdrop-blur-xl">
        <div className="mx-auto max-w-[1600px] px-3 sm:px-6 h-16 flex items-center justify-between gap-3">
          <div className="flex items-center gap-3 min-w-0">
            <div className="relative flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-[var(--border-strong)] bg-[var(--surface-elevated)] shadow-inner">
              <Code2 className="h-5 w-5 text-[var(--accent)]" />
              <span
                className={`absolute -top-1 -right-1 h-2.5 w-2.5 rounded-full ring-2 ring-[var(--bg)] ${
                  isLive ? "bg-[var(--accent)] animate-pulse" : "bg-[var(--ink-dim)]"
                }`}
              />
            </div>
            <div className="min-w-0">
              <div className="flex items-center gap-2">
                <h1 className="font-display text-base sm:text-lg font-extrabold tracking-tight text-[var(--ink)] truncate">
                  NETDIAG LIVE
                </h1>
                <span className="hidden sm:inline-flex items-center rounded-full border border-[var(--border)] bg-[var(--surface)] px-2 py-0.5 font-mono text-[10px] uppercase tracking-widest text-[var(--accent)]">
                  REALTIME LUAU
                </span>
              </div>
              <p className="text-xs text-[var(--ink-muted)] truncate">
                {entries.length} captures • {mapList.length} map
                {lastSyncedAt ? ` • sync ${formatTime(lastSyncedAt)}` : ""}
              </p>
            </div>
          </div>

          <div className="flex items-center gap-1.5 sm:gap-2">
            <div className="inline-flex items-center rounded-xl border border-[var(--border)] bg-[var(--surface)] p-0.5">
              <button
                type="button"
                onClick={() => setActiveView("inspector")}
                className={`min-h-[34px] inline-flex items-center gap-1.5 rounded-lg px-2.5 sm:px-3 text-xs font-bold transition-colors ${
                  activeView === "inspector"
                    ? "bg-[var(--surface-elevated)] text-[var(--accent)]"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                <Code2 className="h-3.5 w-3.5" />
                <span className="hidden md:inline">Inspector</span>
              </button>
              <button
                type="button"
                onClick={() => setActiveView("obfuscator")}
                className={`min-h-[34px] inline-flex items-center gap-1.5 rounded-lg px-2.5 sm:px-3 text-xs font-bold transition-colors ${
                  activeView === "obfuscator"
                    ? "bg-[var(--accent-soft)] text-[var(--accent)]"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                <Shield className="h-3.5 w-3.5" />
                <span>OBF</span>
              </button>
            </div>

            <button
              type="button"
              onClick={() => setIsLive((v) => !v)}
              aria-label="Toggle realtime polling"
              className="min-h-[40px] inline-flex items-center gap-1.5 rounded-xl border border-[var(--border)] bg-[var(--surface)] px-2.5 sm:px-3 text-xs font-semibold transition-colors hover:border-[var(--border-strong)]"
            >
              <Radio
                className={`h-3.5 w-3.5 ${
                  isLive ? "text-[var(--accent)]" : "text-[var(--ink-dim)]"
                }`}
              />
              <span className="hidden sm:inline">{isLive ? "LIVE" : "PAUSED"}</span>
            </button>

            <button
              type="button"
              onClick={() => void fetchEntries()}
              aria-label="Refresh captures"
              className="min-h-[40px] min-w-[40px] inline-flex items-center justify-center rounded-xl border border-[var(--border)] bg-[var(--surface)] text-[var(--ink-muted)] transition-colors hover:text-[var(--ink)] hover:border-[var(--border-strong)]"
            >
              <RefreshCw className={`h-4 w-4 ${isSyncing ? "animate-spin text-[var(--accent)]" : ""}`} />
            </button>

            <button
              type="button"
              onClick={() => setConnectOpen(true)}
              className="min-h-[40px] shrink-0 whitespace-nowrap inline-flex items-center gap-1.5 rounded-xl bg-[var(--accent)] px-3 sm:px-4 text-xs font-bold text-[oklch(0.12_0.015_258)] transition-transform active:scale-95"
            >
              <Link2 className="h-3.5 w-3.5 shrink-0" />
              <span>Connect</span>
              <span className="hidden sm:inline">RBX</span>
            </button>
          </div>
        </div>

        {/* Horizontal Map Pills & Quick Filters */}
        {activeView === "inspector" && (
        <div className="border-t border-[var(--border)] bg-[oklch(0.145_0.014_258/0.7)]">
          <div className="mx-auto max-w-[1600px] px-3 sm:px-6 py-2.5 flex flex-col gap-2.5 md:flex-row md:items-center md:justify-between">
            <div className="flex items-center gap-1.5 overflow-x-auto thin-scroll pb-0.5">
              <button
                type="button"
                onClick={() => setSelectedMap("ALL")}
                className={`shrink-0 min-h-[34px] inline-flex items-center gap-1.5 rounded-lg px-3 text-xs font-semibold transition-colors ${
                  selectedMap === "ALL"
                    ? "bg-[var(--surface-elevated)] text-[var(--ink)] border border-[var(--border-strong)]"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)] border border-transparent"
                }`}
              >
                <MapPin className="h-3.5 w-3.5 text-[var(--accent)]" />
                Semua Map ({entries.length})
              </button>
              {mapList.map(([mapName, count]) => (
                <button
                  key={mapName}
                  type="button"
                  onClick={() => setSelectedMap(mapName)}
                  className={`shrink-0 min-h-[34px] inline-flex items-center gap-1.5 rounded-lg px-3 text-xs font-medium transition-colors ${
                    selectedMap === mapName
                      ? "bg-[var(--accent-soft)] text-[var(--accent)] border border-[var(--accent)]"
                      : "bg-[var(--surface)] text-[var(--ink-muted)] border border-[var(--border)] hover:text-[var(--ink)]"
                  }`}
                >
                  <span className="max-w-[160px] truncate">{mapName}</span>
                  <span className="font-mono text-[10px] opacity-80">{count}</span>
                </button>
              ))}
            </div>

            <div className="flex items-center gap-2">
              <div className="relative flex-1 md:w-64">
                <Search className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 h-3.5 w-3.5 text-[var(--ink-dim)]" />
                <input
                  type="search"
                  value={query}
                  onChange={(e) => setQuery(e.target.value)}
                  placeholder="Cari script, map, remote..."
                  className="w-full min-h-[36px] rounded-lg border border-[var(--border)] bg-[var(--surface-code)] pl-8 pr-3 text-xs text-[var(--ink)] placeholder:text-[var(--ink-dim)] focus:border-[var(--accent)] focus:outline-none"
                />
              </div>
              <div className="flex items-center rounded-lg border border-[var(--border)] bg-[var(--surface-code)] p-0.5">
                {(["ALL", "decompile", "remote", "state"] as const).map((t) => (
                  <button
                    key={t}
                    type="button"
                    onClick={() => setSelectedType(t)}
                    className={`min-h-[30px] rounded-md px-2 text-[11px] font-semibold uppercase tracking-wide transition-colors ${
                      selectedType === t
                        ? "bg-[var(--surface-elevated)] text-[var(--ink)]"
                        : "text-[var(--ink-dim)] hover:text-[var(--ink-muted)]"
                    }`}
                  >
                    {t === "ALL" ? "All" : t === "decompile" ? "Dec" : t}
                  </button>
                ))}
              </div>
            </div>
          </div>
        </div>
        )}
      </header>

      {activeView === "obfuscator" ? (
        <ObfuscatorPanel initialCode={obfSeedCode} initialFilename={obfSeedName} />
      ) : (
      <main className="mx-auto w-full max-w-[1600px] flex-1 grid grid-cols-1 lg:grid-cols-[410px_minmax(0,1fr)] gap-0 lg:gap-5 px-3 sm:px-6 py-4">
        {/* Left Feed: Grouped by Day + Date */}
        <section className="flex flex-col gap-3 min-w-0">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-xs font-semibold text-[var(--ink-muted)]">
              <Activity className="h-3.5 w-3.5 text-[var(--accent)]" />
              <span>FEED CAPTURES ({filteredEntries.length})</span>
            </div>
            <div className="flex items-center gap-2">
              {entries.length > 0 && (
                <button
                  type="button"
                  onClick={() => void handleClearAll()}
                  className="min-h-[32px] inline-flex items-center gap-1 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2.5 text-[11px] font-medium text-[var(--danger)] hover:bg-[oklch(0.68_0.19_22/0.12)]"
                >
                  <Trash2 className="h-3 w-3" />
                  Clear
                </button>
              )}
            </div>
          </div>

          {dayGroups.length === 0 ? (
            <div className="obsidian-grid rounded-2xl border border-dashed border-[var(--border-strong)] bg-[var(--surface)] p-8 text-center">
              <FileCode2 className="mx-auto h-9 w-9 text-[var(--accent)] opacity-80" />
              <h2 className="mt-3 font-display text-base font-bold text-[var(--ink)]">
                Menunggu Payload dari Roblox
              </h2>
              <p className="mt-1.5 text-xs leading-relaxed text-[var(--ink-muted)]">
                Klik tombol <span className="font-mono text-[var(--accent)]">Connect RBX</span> untuk salin URL, lalu klik{" "}
                <span className="font-mono text-[var(--accent-amber)]">Decompile</span> atau{" "}
                <span className="font-mono text-[var(--accent)]">Send Web</span> di SimpleSpy.
              </p>
              <button
                type="button"
                onClick={() => setConnectOpen(true)}
                className="mt-4 min-h-[40px] inline-flex items-center gap-2 rounded-xl border border-[var(--border-strong)] bg-[var(--surface-elevated)] px-4 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
              >
                <Link2 className="h-3.5 w-3.5 text-[var(--accent)]" />
                Salin Snippet Connect RBX
              </button>
            </div>
          ) : (
            <div className="flex flex-col gap-5 lg:max-h-[calc(100vh-195px)] lg:overflow-y-auto thin-scroll lg:pr-1">
              {dayGroups.map((group) => (
                <div key={group.dayLabel} className="flex flex-col gap-2">
                  <div className="sticky top-0 z-10 flex items-center gap-2 py-1 bg-[oklch(0.125_0.014_258/0.9)] backdrop-blur-sm">
                    <span className="font-mono text-[11px] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      {group.dayLabel}
                    </span>
                    <div className="h-px flex-1 bg-[var(--border)]" />
                  </div>

                  <AnimatePresence initial={false}>
                    {group.entries.map((entry) => {
                      const meta = TYPE_META[entry.entryType] ?? TYPE_META.remote;
                      const isSelected = activeEntry?.id === entry.id;
                      return (
                        <motion.article
                          key={entry.id}
                          layout
                          initial={{ opacity: 0, y: 8 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, scale: 0.98 }}
                          transition={SPRING_FAST}
                          onClick={() => {
                            setSelectedId(entry.id);
                            setMobileSheetOpen(true);
                          }}
                          className={`group cursor-pointer rounded-2xl border p-3.5 transition-colors ${
                            isSelected
                              ? "border-[var(--accent)] bg-[var(--surface-elevated)] shadow-[0_0_0_1px_var(--accent-soft)]"
                              : "border-[var(--border)] bg-[var(--surface)] hover:border-[var(--border-strong)]"
                          }`}
                        >
                          <div className="flex items-start justify-between gap-2">
                            <div className="min-w-0 flex-1">
                              <div className="flex items-center gap-1.5 flex-wrap">
                                <span
                                  style={{ backgroundColor: meta.bg, color: meta.text }}
                                  className="inline-flex items-center gap-1 rounded-md px-1.5 py-0.5 font-mono text-[10px] font-bold tracking-wider"
                                >
                                  <span
                                    style={{ backgroundColor: meta.dot }}
                                    className="h-1.5 w-1.5 rounded-full"
                                  />
                                  {meta.label}
                                </span>
                                <span className="truncate font-mono text-[11px] text-[var(--ink-muted)]">
                                  {entry.mapName}
                                </span>
                              </div>
                              <h3 className="mt-1.5 truncate font-display text-sm font-bold text-[var(--ink)]">
                                {entry.title}
                              </h3>
                              {entry.path && (
                                <p className="mt-0.5 truncate font-mono text-[11px] text-[var(--ink-dim)]">
                                  {entry.path}
                                </p>
                              )}
                            </div>

                            <button
                              type="button"
                              onClick={(ev) => {
                                ev.stopPropagation();
                                void copyText(entry.code, entry.id);
                              }}
                              aria-label={`Copy ${entry.title}`}
                              className="min-h-[38px] min-w-[38px] shrink-0 inline-flex items-center justify-center rounded-xl border border-[var(--border)] bg-[var(--surface-code)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
                            >
                              {copiedId === entry.id ? (
                                <Check className="h-4 w-4 text-[var(--accent)]" />
                              ) : (
                                <Copy className="h-4 w-4" />
                              )}
                            </button>
                          </div>

                          <div className="mt-2.5 flex items-center justify-between text-[11px] font-mono text-[var(--ink-dim)]">
                            <span>{formatTime(entry.createdAt)}</span>
                            <span>
                              {entry.lineCount} baris • {formatBytes(entry.byteSize)}
                            </span>
                          </div>
                        </motion.article>
                      );
                    })}
                  </AnimatePresence>
                </div>
              ))}
            </div>
          )}
        </section>

        {/* Right Code Inspector (Desktop Sticky + Mobile Full-Screen Sheet) */}
        <section
          className={`${
            mobileSheetOpen
              ? "fixed inset-0 z-40 flex flex-col bg-[var(--bg)] p-3 sm:p-5 lg:static lg:z-auto lg:p-0"
              : "hidden lg:flex lg:flex-col"
          } min-w-0`}
        >
          {activeEntry ? (
            <div className="flex flex-1 flex-col overflow-hidden rounded-2xl border border-[var(--border)] bg-[var(--surface)] lg:sticky lg:top-[132px] lg:max-h-[calc(100vh-152px)]">
              {/* Inspector Header */}
              <div className="border-b border-[var(--border)] bg-[var(--surface-elevated)] p-3.5 sm:p-4">
                <div className="flex items-start justify-between gap-3">
                  <div className="min-w-0">
                    <div className="flex items-center gap-2 flex-wrap">
                      <span
                        style={{
                          backgroundColor: TYPE_META[activeEntry.entryType].bg,
                          color: TYPE_META[activeEntry.entryType].text,
                        }}
                        className="rounded-md px-2 py-0.5 font-mono text-[10px] font-bold tracking-wider"
                      >
                        {TYPE_META[activeEntry.entryType].label}
                      </span>
                      <span className="font-mono text-xs text-[var(--accent)]">
                        {activeEntry.mapName}
                      </span>
                      <span className="font-mono text-[11px] text-[var(--ink-dim)]">
                        #{activeEntry.placeId}
                      </span>
                    </div>
                    <h2 className="mt-1.5 font-display text-lg font-extrabold text-[var(--ink)] break-all">
                      {activeEntry.title}
                    </h2>
                    <p className="mt-1 font-mono text-[11px] text-[var(--ink-muted)]">
                      {formatFullTimestamp(activeEntry.createdAt)} • {activeEntry.lineCount} baris •{" "}
                      {formatBytes(activeEntry.byteSize)}
                    </p>
                  </div>

                  <button
                    type="button"
                    onClick={() => setMobileSheetOpen(false)}
                    aria-label="Close code inspector"
                    className="lg:hidden min-h-[40px] min-w-[40px] inline-flex items-center justify-center rounded-xl border border-[var(--border)] bg-[var(--surface)] text-[var(--ink)]"
                  >
                    <X className="h-5 w-5" />
                  </button>
                </div>

                {activeEntry.path && (
                  <div className="mt-2.5 rounded-lg border border-[var(--border)] bg-[var(--surface-code)] px-2.5 py-1.5 font-mono text-[11px] text-[var(--ink-muted)] break-all">
                    <span className="text-[var(--ink-dim)]">path: </span>
                    {activeEntry.path}
                  </div>
                )}

                {/* Action Bar (≥44px touch targets) */}
                <div className="mt-3 flex flex-wrap items-center gap-2">
                  <button
                    type="button"
                    onClick={() => void copyText(activeEntry.code, `main-${activeEntry.id}`)}
                    className="min-h-[44px] flex-1 sm:flex-none inline-flex items-center justify-center gap-2 rounded-xl bg-[var(--accent)] px-4 text-xs font-bold text-[oklch(0.12_0.015_258)] transition-transform active:scale-95"
                  >
                    {copiedId === `main-${activeEntry.id}` ? (
                      <>
                        <Check className="h-4 w-4" />
                        Tersalin!
                      </>
                    ) : (
                      <>
                        <Copy className="h-4 w-4" />
                        Copy Code
                      </>
                    )}
                  </button>

                  <button
                    type="button"
                    onClick={() => handleDownload(activeEntry)}
                    className="min-h-[44px] inline-flex items-center gap-1.5 rounded-xl border border-[var(--border)] bg-[var(--surface)] px-3.5 text-xs font-semibold text-[var(--ink)] hover:border-[var(--border-strong)]"
                  >
                    <Download className="h-4 w-4 text-[var(--accent-amber)]" />
                    .lua
                  </button>

                  <button
                    type="button"
                    onClick={() => {
                      const safe = `${activeEntry.mapName}_${activeEntry.title}`.replace(/[^a-zA-Z0-9_-]+/g, "_");
                      setObfSeedCode(activeEntry.code);
                      setObfSeedName(`${safe}.lua`);
                      setMobileSheetOpen(false);
                      setActiveView("obfuscator");
                    }}
                    className="min-h-[44px] inline-flex items-center gap-1.5 rounded-xl border border-[var(--accent)] bg-[var(--accent-soft)] px-3.5 text-xs font-bold text-[var(--accent)] hover:brightness-110"
                  >
                    <Shield className="h-4 w-4" />
                    Obfuscate
                  </button>

                  <button
                    type="button"
                    onClick={() => setWrapLines((w) => !w)}
                    className={`min-h-[44px] inline-flex items-center gap-1.5 rounded-xl border px-3 text-xs font-semibold ${
                      wrapLines
                        ? "border-[var(--accent)] bg-[var(--accent-soft)] text-[var(--accent)]"
                        : "border-[var(--border)] bg-[var(--surface)] text-[var(--ink-muted)]"
                    }`}
                  >
                    <WrapText className="h-4 w-4" />
                    Wrap
                  </button>

                  <button
                    type="button"
                    onClick={() => void handleDelete(activeEntry.id)}
                    aria-label="Delete capture"
                    className="min-h-[44px] min-w-[44px] inline-flex items-center justify-center rounded-xl border border-[var(--border)] bg-[var(--surface)] text-[var(--danger)] hover:bg-[oklch(0.68_0.19_22/0.12)]"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </div>
              </div>

              {/* Line-Numbered Code Surface */}
              <div className="flex-1 overflow-auto code-scroll bg-[var(--surface-code)] p-3 sm:p-4 font-mono text-xs leading-6">
                <table className="w-full border-collapse">
                  <tbody>
                    {codeLines.map((line, idx) => (
                      <tr key={idx} className="hover:bg-[oklch(0.20_0.015_258/0.45)]">
                        <td className="select-none pr-3 text-right align-top text-[11px] text-[var(--ink-dim)] w-10">
                          {idx + 1}
                        </td>
                        <td
                          className={`text-[var(--ink)] ${
                            wrapLines ? "whitespace-pre-wrap break-all" : "whitespace-pre"
                          }`}
                        >
                          {line.length === 0 ? " " : line}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          ) : (
            <div className="obsidian-grid flex flex-1 flex-col items-center justify-center rounded-2xl border border-[var(--border)] bg-[var(--surface)] p-10 text-center">
              <Code2 className="h-10 w-10 text-[var(--ink-dim)]" />
              <p className="mt-3 font-display text-base font-bold text-[var(--ink)]">
                Pilih Capture di Kiri
              </p>
              <p className="mt-1 text-xs text-[var(--ink-muted)]">
                Hasil Decompile & Remote yang dikirim dari Roblox akan muncul otomatis di sini.
              </p>
            </div>
          )}
        </section>
      </main>
      )}

      {/* Connect RBX Modal */}
      <AnimatePresence>
        {connectOpen && (
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-sm"
            onClick={() => setConnectOpen(false)}
          >
            <motion.div
              initial={{ opacity: 0, scale: 0.96, y: 8 }}
              animate={{ opacity: 1, scale: 1, y: 0 }}
              exit={{ opacity: 0, scale: 0.96, y: 8 }}
              transition={SPRING_FAST}
              onClick={(e) => e.stopPropagation()}
              className="w-full max-w-xl rounded-2xl border border-[var(--border-strong)] bg-[var(--surface)] p-5 shadow-2xl"
            >
              <div className="flex items-center justify-between">
                <h2 className="font-display text-lg font-extrabold text-[var(--ink)]">
                  Hubungkan Roblox ke Dashboard
                </h2>
                <button
                  type="button"
                  onClick={() => setConnectOpen(false)}
                  aria-label="Close modal"
                  className="min-h-[36px] min-w-[36px] inline-flex items-center justify-center rounded-lg border border-[var(--border)] text-[var(--ink-muted)] hover:text-[var(--ink)]"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <p className="mt-2 text-xs leading-relaxed text-[var(--ink-muted)]">
                Jalankan 2 baris ini di executor Roblox-mu. Setiap kali kamu klik{" "}
                <span className="font-mono text-[var(--accent-amber)]">Decompile</span> atau{" "}
                <span className="font-mono text-[var(--accent)]">Send Web</span> di SimpleSpy, kode langsung masuk ke halaman ini secara realtime.
              </p>
              <pre className="mt-3 overflow-x-auto rounded-xl border border-[var(--border)] bg-[var(--surface-code)] p-3.5 font-mono text-xs text-[var(--accent)]">
                {connectSnippet}
              </pre>
              <div className="mt-4 flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => void copyText(connectSnippet, "connect-snippet")}
                  className="min-h-[42px] inline-flex items-center gap-2 rounded-xl bg-[var(--accent)] px-4 text-xs font-bold text-[oklch(0.12_0.015_258)]"
                >
                  {copiedId === "connect-snippet" ? (
                    <>
                      <Check className="h-4 w-4" />
                      Snippet Tersalin!
                    </>
                  ) : (
                    <>
                      <Copy className="h-4 w-4" />
                      Copy Loadstring
                    </>
                  )}
                </button>
              </div>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
