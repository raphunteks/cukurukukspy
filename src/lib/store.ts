import { Redis } from "@upstash/redis";
import { promises as fs } from "node:fs";
import path from "node:path";
import os from "node:os";
import type { CaptureEntry } from "./types";

const REDIS_KEY = "net_diag:entries:v1";
const MAX_ENTRIES = 250;
const LOCAL_STORE_PATH = path.join(os.tmpdir(), "net_diag_web_entries_v1.json");

let memoryCache: CaptureEntry[] | null = null;

function getRedisClient(): Redis | null {
  const url = process.env.KV_REST_API_URL || process.env.UPSTASH_REDIS_REST_URL;
  const token = process.env.KV_REST_API_TOKEN || process.env.UPSTASH_REDIS_REST_TOKEN;
  if (url && token) {
    return new Redis({ url, token });
  }
  return null;
}

async function readLocal(): Promise<CaptureEntry[]> {
  if (memoryCache) return memoryCache;
  try {
    const raw = await fs.readFile(LOCAL_STORE_PATH, "utf-8");
    const parsed = JSON.parse(raw);
    if (Array.isArray(parsed)) {
      memoryCache = parsed as CaptureEntry[];
      return memoryCache;
    }
  } catch {
    // First run or file does not exist yet
  }
  memoryCache = [];
  return memoryCache;
}

async function writeLocal(entries: CaptureEntry[]): Promise<void> {
  memoryCache = entries;
  try {
    await fs.writeFile(LOCAL_STORE_PATH, JSON.stringify(entries), "utf-8");
  } catch {
    // Non-fatal in read-only edge/serverless environments without Redis
  }
}

export async function listEntries(): Promise<CaptureEntry[]> {
  const redis = getRedisClient();
  if (redis) {
    const raw = await redis.lrange<string | CaptureEntry>(REDIS_KEY, 0, MAX_ENTRIES - 1);
    return raw
      .map((item) => (typeof item === "string" ? (JSON.parse(item) as CaptureEntry) : item))
      .filter((item): item is CaptureEntry => Boolean(item && item.id));
  }
  return readLocal();
}

export async function addEntry(entry: CaptureEntry): Promise<CaptureEntry> {
  const redis = getRedisClient();
  if (redis) {
    await redis.lpush(REDIS_KEY, JSON.stringify(entry));
    await redis.ltrim(REDIS_KEY, 0, MAX_ENTRIES - 1);
    return entry;
  }
  const current = await readLocal();
  const next = [entry, ...current].slice(0, MAX_ENTRIES);
  await writeLocal(next);
  return entry;
}

export async function deleteEntry(id: string): Promise<boolean> {
  const entries = await listEntries();
  const filtered = entries.filter((e) => e.id !== id);
  if (filtered.length === entries.length) return false;

  const redis = getRedisClient();
  if (redis) {
    await redis.del(REDIS_KEY);
    if (filtered.length > 0) {
      await redis.rpush(REDIS_KEY, ...filtered.map((e) => JSON.stringify(e)));
    }
    return true;
  }
  await writeLocal(filtered);
  return true;
}

export async function clearAllEntries(): Promise<void> {
  const redis = getRedisClient();
  if (redis) {
    await redis.del(REDIS_KEY);
    return;
  }
  await writeLocal([]);
}
