/**
 * Canvas Command Schema
 *
 * CanvasX commands are the ONLY interface between AI agents and canvas state.
 * This schema is adapter-independent — Fabric.js is just one rendering adapter.
 *
 * ARCHITECTURE PRINCIPLE:
 *   - CanvasCommand schema = stable public contract
 *   - Fabric.js (packages/fabric-web-adapter) = one rendering adapter
 *   - Future adapters (server-side, three.js, native) just implement the same contract
 *
 * INVARIANT: No AI agent may modify canvas state except through validated CanvasCommands.
 */

import { z } from 'zod';

// ─── Relation Types ────────────────────────────────────────────────────────────

export const ConnectorRelationSchema = z.enum([
  'depends_on',
  'inspires',
  'belongs_to',
  'leads_to',
  'blocks',
]);

// ─── Sticky Colors ─────────────────────────────────────────────────────────────

export const StickyColorSchema = z.enum([
  'yellow',
  'blue',
  'green',
  'pink',
  'orange',
  'purple',
  'gray',
]);

// ─── Individual Command Schemas ────────────────────────────────────────────────

export const CreateFrameCommandSchema = z.object({
  id: z.string().min(1),
  type: z.literal('createFrame'),
  args: z.object({
    frameId: z.string().min(1),
    title: z.string().min(1),
    x: z.number(),
    y: z.number(),
    width: z.number().positive(),
    height: z.number().positive(),
    backgroundColor: z.string().optional(),
  }),
});

export const CreateStickyCommandSchema = z.object({
  id: z.string().min(1),
  type: z.literal('createSticky'),
  args: z.object({
    stickyId: z.string().min(1),
    frameId: z.string().min(1),
    text: z.string().min(1),
    x: z.number(),
    y: z.number(),
    color: StickyColorSchema.default('yellow'),
    width: z.number().positive().optional(),
    height: z.number().positive().optional(),
  }),
});

export const ConnectCommandSchema = z.object({
  id: z.string().min(1),
  type: z.literal('connect'),
  args: z.object({
    connectorId: z.string().min(1),
    fromId: z.string().min(1),
    toId: z.string().min(1),
    relation: ConnectorRelationSchema,
    label: z.string().optional(),
  }),
});

export const SetLabelCommandSchema = z.object({
  id: z.string().min(1),
  type: z.literal('setLabel'),
  args: z.object({
    objectId: z.string().min(1),
    label: z.string(),
  }),
});

export const DeleteObjectCommandSchema = z.object({
  id: z.string().min(1),
  type: z.literal('deleteObject'),
  args: z.object({
    objectId: z.string().min(1),
    /**
     * Required: reason for deletion (for audit log and undo).
     * AI agents MUST provide a clear rationale.
     */
    reason: z.string().min(5),
  }),
});

// ─── Discriminated Union ───────────────────────────────────────────────────────

export const CanvasCommandSchema = z.discriminatedUnion('type', [
  CreateFrameCommandSchema,
  CreateStickyCommandSchema,
  ConnectCommandSchema,
  SetLabelCommandSchema,
  DeleteObjectCommandSchema,
]);

// ─── Batch Schema ──────────────────────────────────────────────────────────────

export const CanvasCommandBatchSchema = z.object({
  /**
   * Batch identifier — links to the agent run that produced this batch.
   */
  batchId: z.string().min(1),

  /**
   * Board the commands target.
   */
  boardId: z.string().min(1),

  /**
   * Agent that produced this batch (for audit).
   */
  producedBy: z.string().min(1),

  /**
   * Commands to execute in order.
   * At least 1 command required.
   */
  commands: z.array(CanvasCommandSchema).min(1),

  /**
   * Human-readable explanation of what this batch achieves.
   * Required for transparency and review.
   */
  rationale: z.string().min(20),
});

// ─── Types ─────────────────────────────────────────────────────────────────────

export type CanvasCommand = z.infer<typeof CanvasCommandSchema>;
export type CanvasCommandBatch = z.infer<typeof CanvasCommandBatchSchema>;
export type CreateFrameCommand = z.infer<typeof CreateFrameCommandSchema>;
export type CreateStickyCommand = z.infer<typeof CreateStickyCommandSchema>;
export type ConnectCommand = z.infer<typeof ConnectCommandSchema>;
export type SetLabelCommand = z.infer<typeof SetLabelCommandSchema>;
export type DeleteObjectCommand = z.infer<typeof DeleteObjectCommandSchema>;
export type ConnectorRelation = z.infer<typeof ConnectorRelationSchema>;
export type StickyColor = z.infer<typeof StickyColorSchema>;

// ─── Validation ────────────────────────────────────────────────────────────────

export function validateCanvasCommandBatch(raw: unknown): {
  valid: boolean;
  data?: CanvasCommandBatch;
  errors: Array<{ commandIndex?: number; commandId?: string; message: string }>;
} {
  const result = CanvasCommandBatchSchema.safeParse(raw);
  if (result.success) {
    return { valid: true, data: result.data, errors: [] };
  }
  return {
    valid: false,
    errors: result.error.errors.map((e) => {
      const path = e.path.join('.');
      const commandIndexMatch = path.match(/^commands\.(\d+)/);
      const commandIndex = commandIndexMatch ? parseInt(commandIndexMatch[1] ?? '0', 10) : undefined;
      const base: { message: string; commandIndex?: number; commandId?: string } = {
        message: `${path}: ${e.message}`,
      };
      if (commandIndex !== undefined) base.commandIndex = commandIndex;
      return base;
    }),
  };
}

/**
 * Validate that a batch contains no duplicate object IDs.
 * Semantic check run AFTER schema validation.
 */
export function checkDuplicateIds(batch: CanvasCommandBatch): string[] {
  const ids = new Set<string>();
  const duplicates: string[] = [];
  for (const cmd of batch.commands) {
    let objectId: string | undefined;
    if (cmd.type === 'createFrame') objectId = cmd.args.frameId;
    if (cmd.type === 'createSticky') objectId = cmd.args.stickyId;
    if (cmd.type === 'connect') objectId = cmd.args.connectorId;
    if (objectId) {
      if (ids.has(objectId)) {
        duplicates.push(objectId);
      }
      ids.add(objectId);
    }
  }
  return duplicates;
}
