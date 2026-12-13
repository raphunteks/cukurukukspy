import { z } from "zod";

export const EntryTypeSchema = z.enum(["decompile", "remote", "state"]);
export type EntryType = z.infer<typeof EntryTypeSchema>;

export const IngestPayloadSchema = z.object({
  mapName: z.string().trim().min(1).max(160).default("Unknown Map"),
  placeId: z.union([z.number(), z.string()]).transform((v) => String(v)).default("0"),
  entryType: EntryTypeSchema.default("decompile"),
  title: z.string().trim().min(1).max(200).default("Untitled Script"),
  path: z.string().max(500).default(""),
  caller: z.string().max(500).default(""),
  method: z.string().max(80).default(""),
  direction: z.string().max(24).default("OUT"),
  code: z.string().min(1).max(2_000_000),
  returnValue: z.string().max(50_000).optional(),
  timestamp: z.number().optional(),
});

export type IngestPayload = z.infer<typeof IngestPayloadSchema>;

export interface CaptureEntry {
  id: string;
  mapName: string;
  placeId: string;
  entryType: EntryType;
  title: string;
  path: string;
  caller: string;
  method: string;
  direction: string;
  code: string;
  returnValue?: string;
  createdAt: number; // Unix ms
  lineCount: number;
  byteSize: number;
}
