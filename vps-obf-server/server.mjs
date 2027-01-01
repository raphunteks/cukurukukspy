import http from "node:http";
import fs from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import crypto from "node:crypto";
import { execFile } from "node:child_process";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

const PORT = Number(process.env.PORT || 4100);
const HOST = process.env.HOST || "0.0.0.0";
const API_KEY = (process.env.OBF_API_KEY || "").trim();
const PROMETHEUS_DIR = process.env.PROMETHEUS_DIR || "/opt/cukurukuk-obf/Prometheus";
const LUA_BIN = process.env.LUA_BIN || "lua";
const LUAU_COMPILE_BIN = process.env.LUAU_COMPILE_BIN || "luau-compile";
const MAX_BODY_BYTES = 4_000_000;

function safeEqual(a, b) {
  const ba = Buffer.from(String(a || ""), "utf8");
  const bb = Buffer.from(String(b || ""), "utf8");
  if (ba.length !== bb.length) return false;
  return crypto.timingSafeEqual(ba, bb);
}

function buildPrometheusConfig(preset, seed) {
  if (preset === "minify") {
    return `return {
  LuaVersion = "LuaU",
  VarNamePrefix = "",
  NameGenerator = "MangledShuffled",
  PrettyPrint = false,
  Seed = ${seed},
  Steps = {},
}`;
  }
  if (preset === "roblox_vm") {
    return `return {
  LuaVersion = "LuaU",
  VarNamePrefix = "",
  NameGenerator = "MangledShuffled",
  PrettyPrint = false,
  Seed = ${seed},
  Steps = {
    { Name = "Vmify", Settings = {} },
    { Name = "EncryptStrings", Settings = { HoistVmStrings = true } },
    { Name = "AntiTamper", Settings = { UseDebug = false } },
    { Name = "ConstantArray", Settings = { Threshold = 1, StringsOnly = true, Shuffle = true, Rotate = true, LocalWrapperThreshold = 0 } },
    { Name = "WrapInFunction", Settings = {} },
  },
}`;
  }
  if (preset === "medium") {
    return `return {
  LuaVersion = "LuaU",
  VarNamePrefix = "",
  NameGenerator = "MangledShuffled",
  PrettyPrint = false,
  Seed = ${seed},
  Steps = {
    { Name = "Vmify", Settings = {} },
    { Name = "EncryptStrings", Settings = { HoistVmStrings = true } },
    { Name = "AntiTamper", Settings = { UseDebug = false } },
    { Name = "ConstantArray", Settings = { Threshold = 1, StringsOnly = true, Shuffle = true, Rotate = true, LocalWrapperThreshold = 0 } },
    { Name = "WrapInFunction", Settings = {} },
    { Name = "Cff", Settings = { ExcludeVm = true } },
  },
}`;
  }
  // Default: "luau_lite" — Register VM + Random Seed + Encrypted Strings + Shuffled ConstantArray (ringan & cepat di Delta/Mobile!)
  return `return {
  LuaVersion = "LuaU",
  VarNamePrefix = "",
  NameGenerator = "MangledShuffled",
  PrettyPrint = false,
  Seed = ${seed},
  Steps = {
    { Name = "Vmify", Settings = {} },
    { Name = "EncryptStrings", Settings = { HoistVmStrings = true } },
    { Name = "ConstantArray", Settings = { Threshold = 1, StringsOnly = true, Shuffle = true, Rotate = true, LocalWrapperThreshold = 0 } },
    { Name = "WrapInFunction", Settings = {} },
  },
}`;
}

function sendJson(res, status, obj) {
  const payload = JSON.stringify(obj);
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Content-Length": Buffer.byteLength(payload),
  });
  res.end(payload);
}

async function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on("data", (c) => {
      total += c.length;
      if (total > MAX_BODY_BYTES) {
        reject(new Error("BODY_TOO_LARGE"));
        req.destroy();
        return;
      }
      chunks.push(c);
    });
    req.on("end", () => resolve(Buffer.concat(chunks).toString("utf8")));
    req.on("error", reject);
  });
}

async function runObfuscation(code, preset) {
  const workDir = await fs.mkdtemp(path.join(os.tmpdir(), "ck-obf-"));
  const inFile = path.join(workDir, "input.lua");
  const outFile = path.join(workDir, "output.lua");
  const cfgFile = path.join(workDir, "cfg.lua");
  const seed = crypto.randomInt(100000, 2147483640);
  const startedAt = Date.now();

  try {
    await fs.writeFile(inFile, code, "utf8");
    await fs.writeFile(cfgFile, buildPrometheusConfig(preset, seed), "utf8");

    const shim =
      "math.log10 = math.log10 or function(x) return math.log(x, 10) end; unpack = unpack or table.unpack";

    await execFileAsync(
      LUA_BIN,
      ["-e", shim, path.join(PROMETHEUS_DIR, "cli.lua"), "--config", cfgFile, "--out", outFile, inFile],
      { cwd: PROMETHEUS_DIR, timeout: 48_000, maxBuffer: 16 * 1024 * 1024 }
    );

    const obfCode = await fs.readFile(outFile, "utf8");
    let luauVerified = false;
    try {
      await execFileAsync(LUAU_COMPILE_BIN, ["--binary", outFile], {
        timeout: 10_000,
        maxBuffer: 16 * 1024 * 1024,
      });
      luauVerified = true;
    } catch {
      luauVerified = false;
    }

    return {
      ok: true,
      code: obfCode,
      preset,
      seed,
      luauVerified,
      durationMs: Date.now() - startedAt,
    };
  } finally {
    await fs.rm(workDir, { recursive: true, force: true }).catch(() => {});
  }
}

const server = http.createServer(async (req, res) => {
  if (req.method === "GET" && req.url === "/health") {
    return sendJson(res, 200, { ok: true, service: "cukurukuk-obf-vps", presets: ["luau_lite", "roblox_vm", "medium", "minify"] });
  }

  if (req.method !== "POST" || req.url !== "/obfuscate") {
    return sendJson(res, 404, { ok: false, error: "Not found" });
  }

  if (API_KEY) {
    const provided = req.headers["x-api-key"];
    if (typeof provided !== "string" || !safeEqual(provided, API_KEY)) {
      return sendJson(res, 401, { ok: false, error: "Unauthorized: invalid x-api-key" });
    }
  }

  try {
    const raw = await readBody(req);
    const data = JSON.parse(raw);
    if (!data || typeof data.code !== "string" || data.code.trim().length === 0) {
      return sendJson(res, 400, { ok: false, error: "Field 'code' wajib diisi." });
    }
    const preset = ["luau_lite", "roblox_vm", "medium", "minify"].includes(data.preset)
      ? data.preset
      : "luau_lite";
    const result = await runObfuscation(data.code, preset);
    return sendJson(res, 200, result);
  } catch (err) {
    const msg = err instanceof Error ? err.message : String(err);
    return sendJson(res, msg === "BODY_TOO_LARGE" ? 413 : 500, {
      ok: false,
      error: `Obfuscation failed: ${msg}`,
    });
  }
});

server.listen(PORT, HOST, () => {
  console.log(`[cukurukuk-obf] listening on http://${HOST}:${PORT} (Prometheus: ${PROMETHEUS_DIR})`);
});
