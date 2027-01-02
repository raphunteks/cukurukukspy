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

function wrap3BlobBit32Vm(innerCode) {
  // Custom shuffled 64-char Base64 alphabet (unique per build)
  const stdAlpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
  const chars = stdAlpha.split("");
  for (let i = chars.length - 1; i > 0; i--) {
    const j = crypto.randomInt(0, i + 1);
    const tmp = chars[i];
    chars[i] = chars[j];
    chars[j] = tmp;
  }
  const alphabet = chars.join("");

  // 4 random non-zero keys (k3 <= 65535 so j * k3 stays exact in IEEE-754 53-bit Luau numbers)
  const k0 = (crypto.randomInt(1, 0x7fffffff) >>> 0) | 1;
  const k1 = (crypto.randomInt(1, 0x7fffffff) >>> 0) | 1;
  const k2 = (crypto.randomInt(1, 0x7fffffff) >>> 0) | 1;
  const k3 = (crypto.randomInt(1, 0xffff) >>> 0) | 1;

  const rawBuf = Buffer.from(innerCode, "utf8");
  const n = rawBuf.length;

  // 32-bit FNV-1a integrity checksum of plaintext VM bytecode
  let csum = 2166136261 >>> 0;
  for (let i = 0; i < n; i++) {
    csum = Math.imul((csum ^ rawBuf[i]) >>> 0, 16777619) >>> 0;
  }

  // Encrypt with 32-bit xorshift + rotate keystream (exact mirror of Luau bit32)
  const enc = Buffer.allocUnsafe(n);
  let s = k0 >>> 0;
  const rotl32 = (v, r) => (((v << r) | (v >>> (32 - r))) >>> 0);
  for (let i = 0; i < n; i++) {
    s = (s ^ ((s << 13) >>> 0)) >>> 0;
    s = (s ^ (s >>> 17)) >>> 0;
    s = (s ^ ((s << 5) >>> 0)) >>> 0;
    const mix = (rotl32((s ^ k1) >>> 0, (i % 15) + 1) ^ ((k2 + Math.imul(i + 1, k3)) >>> 0)) >>> 0;
    enc[i] = rawBuf[i] ^ (mix & 0xff);
  }

  // Encode encrypted bytes with custom Base64 alphabet
  let b64 = "";
  for (let i = 0; i < n; i += 3) {
    const b0 = enc[i];
    const has1 = i + 1 < n;
    const has2 = i + 2 < n;
    const b1 = has1 ? enc[i + 1] : 0;
    const b2 = has2 ? enc[i + 2] : 0;
    const v = ((b0 << 16) | (b1 << 8) | b2) >>> 0;
    b64 += alphabet[(v >>> 18) & 63];
    b64 += alphabet[(v >>> 12) & 63];
    b64 += has1 ? alphabet[(v >>> 6) & 63] : "=";
    b64 += has2 ? alphabet[v & 63] : "=";
  }

  // Split into 3 separate encrypted Base64 blobs
  const p1 = Math.floor(b64.length / 3);
  const p2 = Math.floor((b64.length * 2) / 3);
  const blob1 = b64.slice(0, p1);
  const blob2 = b64.slice(p1, p2);
  const blob3 = b64.slice(p2);

  // Compact single-line 32-bit bit32 Luau interpreter + 3-blob Base64 decoder
  const header = "--[[ ExHub 3-Blob 32-Bit VM ]] ";
  const stub = [
    "return (function(...)",
    "local bit32=bit32",
    "local bxor,band,bor,lshift,rshift,lrotate=bit32.bxor,bit32.band,bit32.bor,bit32.lshift,bit32.rshift,bit32.lrotate",
    "local byte,char,concat=string.byte,string.char,table.concat",
    `local _A=${JSON.stringify(alphabet)}`,
    `local _B={${JSON.stringify(blob1)},${JSON.stringify(blob2)},${JSON.stringify(blob3)}}`,
    `local _K={${k0},${k1},${k2},${k3},${csum},${n}}`,
    "local _M={} for i=1,64 do _M[byte(_A,i)]=i-1 end",
    "local _S=concat(_B) local _L=#_S local _E={} local _ei=0",
    "local i=1 while i<=_L do",
    "local c1=_M[byte(_S,i)] or 0 local c2=_M[byte(_S,i+1)] or 0",
    "local b3=byte(_S,i+2) local b4=byte(_S,i+3)",
    "local c3=(b3 and b3~=61) and (_M[b3] or 0) or 0",
    "local c4=(b4 and b4~=61) and (_M[b4] or 0) or 0",
    "local v=bor(lshift(c1,18),lshift(c2,12),lshift(c3,6),c4)",
    "_ei+=1 _E[_ei]=band(rshift(v,16),255)",
    "if b3 and b3~=61 then _ei+=1 _E[_ei]=band(rshift(v,8),255) end",
    "if b4 and b4~=61 then _ei+=1 _E[_ei]=band(v,255) end",
    "i+=4 end",
    "local _s,_k1,_k2,_k3,_ex,_n=_K[1],_K[2],_K[3],_K[4],_K[5],_K[6]",
    "local _O={} local _cs=2166136261",
    "for j=1,_n do",
    "_s=bxor(_s,lshift(_s,13)) _s=bxor(_s,rshift(_s,17)) _s=bxor(_s,lshift(_s,5))",
    "local _m=bxor(lrotate(bxor(_s,_k1),((j-1)%15)+1),band(_k2+j*_k3,4294967295))",
    "local _b=bxor(_E[j] or 0,band(_m,255))",
    "_O[j]=char(_b)",
    "local _x=bxor(_cs,_b) _cs=band(band(_x,65535)*16777619+lshift(band(rshift(_x,16)*16777619,65535),16),4294967295)",
    "end",
    "if _cs~=_ex then return end",
    "local _fn=loadstring(concat(_O))",
    "if _fn then return _fn(...) end",
    "end)(...)",
  ].join(" ");

  return header + stub;
}

async function runObfuscation(code, preset) {
  const workDir = await fs.mkdtemp(path.join(os.tmpdir(), "ck-obf-"));
  const inFile = path.join(workDir, "input.lua");
  const outFile = path.join(workDir, "output.lua");
  const cfgFile = path.join(workDir, "cfg.lua");
  const seed = crypto.randomInt(100000, 2147483640);
  const startedAt = Date.now();
  const promPreset = preset === "vm_3blob_32" ? "luau_lite" : preset;

  try {
    await fs.writeFile(inFile, code, "utf8");
    await fs.writeFile(cfgFile, buildPrometheusConfig(promPreset, seed), "utf8");

    const shim =
      "math.log10 = math.log10 or function(x) return math.log(x, 10) end; unpack = unpack or table.unpack";

    await execFileAsync(
      LUA_BIN,
      ["-e", shim, path.join(PROMETHEUS_DIR, "cli.lua"), "--config", cfgFile, "--out", outFile, inFile],
      { cwd: PROMETHEUS_DIR, timeout: 48_000, maxBuffer: 16 * 1024 * 1024 }
    );

    let obfCode = await fs.readFile(outFile, "utf8");
    if (preset === "vm_3blob_32") {
      obfCode = wrap3BlobBit32Vm(obfCode);
      await fs.writeFile(outFile, obfCode, "utf8");
    }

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

const VALID_PRESETS = ["vm_3blob_32", "luau_lite", "roblox_vm", "medium", "minify"];

const server = http.createServer(async (req, res) => {
  if (req.method === "GET" && req.url === "/health") {
    return sendJson(res, 200, { ok: true, service: "cukurukuk-obf-vps", presets: VALID_PRESETS });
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
    const preset = VALID_PRESETS.includes(data.preset) ? data.preset : "vm_3blob_32";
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
