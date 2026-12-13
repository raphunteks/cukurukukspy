import type { CaptureEntry } from "./types";

const DAYS_ID = [
  "Minggu",
  "Senin",
  "Selasa",
  "Rabu",
  "Kamis",
  "Jumat",
  "Sabtu",
];

const MONTHS_ID = [
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "Mei",
  "Jun",
  "Jul",
  "Agu",
  "Sep",
  "Okt",
  "Nov",
  "Des",
];

function pad2(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

export function formatDayDate(ts: number): string {
  const d = new Date(ts);
  return `${DAYS_ID[d.getDay()]}, ${pad2(d.getDate())} ${MONTHS_ID[d.getMonth()]} ${d.getFullYear()}`;
}

export function formatTime(ts: number): string {
  const d = new Date(ts);
  return `${pad2(d.getHours())}:${pad2(d.getMinutes())}:${pad2(d.getSeconds())}`;
}

export function formatFullTimestamp(ts: number): string {
  return `${formatDayDate(ts)} • ${formatTime(ts)}`;
}

export function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
}

export interface DayGroup {
  dayLabel: string;
  entries: CaptureEntry[];
}

export function groupByDay(entries: CaptureEntry[]): DayGroup[] {
  const map = new Map<string, CaptureEntry[]>();
  for (const entry of entries) {
    const label = formatDayDate(entry.createdAt);
    const list = map.get(label);
    if (list) {
      list.push(entry);
    } else {
      map.set(label, [entry]);
    }
  }
  return Array.from(map.entries()).map(([dayLabel, list]) => ({
    dayLabel,
    entries: list,
  }));
}
