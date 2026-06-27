/**
 * Artifact Store — content-addressed artifact storage (simplified demo version)
 *
 * ARCHITECTURE PRINCIPLE: Artifacts are the ONLY way agents communicate.
 * Immutable once written. sha256 hash verified on every read.
 *
 * This version uses a simple internal record type (not the strict Zod schema)
 * for maximum flexibility in the demo context.
 *
 * Resolves: F-2002
 */

import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';

// ─── Simple internal artifact record ────────────────────────────────────────────
// (not the strict Zod schema — that's for inter-agent contracts)

export type ArtifactKind =
  | 'requirement'
  | 'spec'
  | 'patch'
  | 'review'
  | 'report'
  | 'release'
  | 'trace';

export interface ArtifactRecord {
  artifactId: string;
  kind: ArtifactKind;
  content_hash: string;
  producedBy: string;
  runId: string;
  filename: string;
  sizeBytes: number;
  createdAt: string;
  tags?: string[];
}

// ─── Write params ───────────────────────────────────────────────────────────────

export interface ArtifactWriteParams {
  type: ArtifactKind;
  producedBy: string;
  runId: string;
  filename?: string;
  tags?: string[];
}

// ─── Write result ───────────────────────────────────────────────────────────────

export interface ArtifactWriteResult {
  artifactId: string;
  content_hash: string;
  deduplicated: boolean;
}

// ─── Store config ───────────────────────────────────────────────────────────────

export interface ArtifactStoreConfig {
  localRoot: string;
  maxSizeBytes?: number;
}

// ─── Store contract ─────────────────────────────────────────────────────────────

export interface ArtifactStoreContract {
  write(content: string | Buffer, params: ArtifactWriteParams): Promise<ArtifactWriteResult>;
  read(artifactId: string): Promise<{ record: ArtifactRecord; content: Buffer }>;
  exists(artifactId: string): Promise<boolean>;
  listByRun(runId: string): Promise<ArtifactRecord[]>;
}

// ─── Local file system store ────────────────────────────────────────────────────

export class LocalArtifactStore implements ArtifactStoreContract {
  private root: string;
  private maxSizeBytes: number;
  private index = new Map<string, ArtifactRecord>();
  private hashIndex = new Map<string, string>(); // hash → artifactId

  constructor(config: ArtifactStoreConfig) {
    this.root = path.resolve(config.localRoot);
    this.maxSizeBytes = config.maxSizeBytes ?? 50 * 1024 * 1024;
  }

  async write(
    content: string | Buffer,
    params: ArtifactWriteParams,
  ): Promise<ArtifactWriteResult> {
    const buf = Buffer.isBuffer(content) ? content : Buffer.from(content, 'utf8');

    if (buf.byteLength > this.maxSizeBytes) {
      throw new Error(`Artifact too large: ${buf.byteLength} bytes exceeds limit`);
    }

    const hash = crypto.createHash('sha256').update(buf).digest('hex');
    const content_hash = `sha256:${hash}`;

    // Deduplication
    const existingId = this.hashIndex.get(content_hash);
    if (existingId !== undefined) {
      return { artifactId: existingId, content_hash, deduplicated: true };
    }

    const artifactId = `artifact-${Date.now()}-${hash.substring(0, 8)}`;
    const now = new Date().toISOString();

    const record: ArtifactRecord = {
      artifactId,
      kind: params.type,
      content_hash,
      producedBy: params.producedBy,
      runId: params.runId,
      filename: params.filename ?? artifactId,
      sizeBytes: buf.byteLength,
      createdAt: now,
      ...(params.tags !== undefined && params.tags.length > 0 ? { tags: params.tags } : {}),
    };

    // Persist to filesystem
    const contentDir = path.join(this.root, 'content');
    const metaDir = path.join(this.root, 'meta');
    await fs.mkdir(contentDir, { recursive: true });
    await fs.mkdir(metaDir, { recursive: true });
    await fs.writeFile(path.join(contentDir, artifactId), buf);
    await fs.writeFile(path.join(metaDir, `${artifactId}.json`), JSON.stringify(record, null, 2), 'utf8');

    this.index.set(artifactId, record);
    this.hashIndex.set(content_hash, artifactId);

    return { artifactId, content_hash, deduplicated: false };
  }

  async read(artifactId: string): Promise<{ record: ArtifactRecord; content: Buffer }> {
    const record = await this.loadMeta(artifactId);
    const content = await fs.readFile(path.join(this.root, 'content', artifactId));

    // Integrity check
    const hash = `sha256:${crypto.createHash('sha256').update(content).digest('hex')}`;
    if (hash !== record.content_hash) {
      throw new Error(`Integrity check failed for ${artifactId}`);
    }

    return { record, content };
  }

  async exists(artifactId: string): Promise<boolean> {
    if (this.index.has(artifactId)) return true;
    try {
      await fs.access(path.join(this.root, 'meta', `${artifactId}.json`));
      return true;
    } catch { return false; }
  }

  async listByRun(runId: string): Promise<ArtifactRecord[]> {
    await this.loadAll();
    return Array.from(this.index.values()).filter((r) => r.runId === runId);
  }

  private async loadMeta(artifactId: string): Promise<ArtifactRecord> {
    if (this.index.has(artifactId)) return this.index.get(artifactId)!;
    const raw = await fs.readFile(path.join(this.root, 'meta', `${artifactId}.json`), 'utf8');
    const record = JSON.parse(raw) as ArtifactRecord;
    this.index.set(artifactId, record);
    return record;
  }

  private async loadAll(): Promise<void> {
    const metaDir = path.join(this.root, 'meta');
    try {
      const files = await fs.readdir(metaDir);
      for (const f of files) {
        if (!f.endsWith('.json')) continue;
        const id = f.replace('.json', '');
        if (!this.index.has(id)) await this.loadMeta(id);
      }
    } catch { /* dir may not exist yet */ }
  }
}

export function createArtifactStore(config: ArtifactStoreConfig): ArtifactStoreContract {
  return new LocalArtifactStore(config);
}
