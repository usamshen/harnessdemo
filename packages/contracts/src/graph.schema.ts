/**
 * Graph Schema
 *
 * Renderer-neutral graph data model for the BoardX Agent Harness workflow graph
 * and the Design Sprint Workshop task graph.
 *
 * ARCHITECTURE PRINCIPLE:
 *   - Graph runtime data = source of truth
 *   - React Flow = one rendering adapter
 *   - Future adapters (server-side layout, native graph, etc.) just implement
 *     the same contract
 *
 * Graph data is persisted as renderer-neutral JSON.
 * No React Flow internal state is stored.
 */

import { z } from 'zod';

// ─── Node Types ────────────────────────────────────────────────────────────────

export const NodeTypeSchema = z.enum([
  'task',           // A concrete implementation task
  'phase',          // A workflow phase (e.g., Understand, Define, Ideate)
  'agent',          // An AI agent node (codex, gemini, claude, etc.)
  'human-approval', // A human reviewer checkpoint
  'gate',           // A policy gate (schema validation, test gate, etc.)
]);

// ─── Node Status ───────────────────────────────────────────────────────────────

export const NodeStatusSchema = z.enum([
  'pending',
  'running',
  'completed',
  'failed',
  'skipped',
]);

// ─── Edge Types ────────────────────────────────────────────────────────────────

export const EdgeTypeSchema = z.enum([
  'sequence',    // One step must complete before the next starts
  'dependency',  // One node's output is required by another
  'data-flow',   // An artifact flows from one node to another
]);

// ─── Agent Executor (for agent nodes) ─────────────────────────────────────────

export const AgentExecutorTypeSchema = z.enum([
  'codex',
  'claude-code',
  'gemini',
  'mock',
  'internal',
]);

// ─── Node Schema ───────────────────────────────────────────────────────────────

export const GraphNodeSchema = z.object({
  id: z.string().min(1),
  type: NodeTypeSchema,
  label: z.string().min(1),
  description: z.string().optional(),
  position: z.object({
    x: z.number(),
    y: z.number(),
  }),
  data: z.record(z.string(), z.unknown()),
  status: NodeStatusSchema.default('pending'),

  /**
   * For agent nodes: which executor runs this agent.
   */
  executor: AgentExecutorTypeSchema.optional(),

  /**
   * Artifact IDs produced by this node (set after execution).
   */
  output_artifact_ids: z.array(z.string()).optional(),

  /**
   * ISO datetime when this node started running.
   */
  started_at: z.string().datetime().optional(),

  /**
   * ISO datetime when this node completed (any terminal state).
   */
  completed_at: z.string().datetime().optional(),
});

// ─── Edge Schema ───────────────────────────────────────────────────────────────

export const GraphEdgeSchema = z.object({
  id: z.string().min(1),
  source: z.string().min(1),
  target: z.string().min(1),
  type: EdgeTypeSchema.default('sequence'),
  label: z.string().optional(),
  /**
   * Whether to animate this edge in the UI (e.g., during active data flow).
   */
  animated: z.boolean().default(false),
  /**
   * Artifact ID that flows along this edge (for data-flow edges).
   */
  artifact_id: z.string().optional(),
});

// ─── Graph Schema ──────────────────────────────────────────────────────────────

export const GraphSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  description: z.string().optional(),
  nodes: z.array(GraphNodeSchema).min(1),
  edges: z.array(GraphEdgeSchema),
  /**
   * Metadata for layout and rendering.
   */
  layout: z
    .object({
      direction: z.enum(['LR', 'TB', 'RL', 'BT']).default('LR'),
      algorithm: z.enum(['dagre', 'elk', 'manual']).default('dagre'),
    })
    .optional(),
  created_at: z.string().datetime().optional(),
});

// ─── Types ─────────────────────────────────────────────────────────────────────

export type Graph = z.infer<typeof GraphSchema>;
export type GraphNode = z.infer<typeof GraphNodeSchema>;
export type GraphEdge = z.infer<typeof GraphEdgeSchema>;
export type NodeType = z.infer<typeof NodeTypeSchema>;
export type NodeStatus = z.infer<typeof NodeStatusSchema>;
export type EdgeType = z.infer<typeof EdgeTypeSchema>;

// ─── Validation ────────────────────────────────────────────────────────────────

export function validateGraph(raw: unknown): {
  valid: boolean;
  data?: Graph;
  errors: string[];
} {
  const result = GraphSchema.safeParse(raw);
  if (result.success) {
    // Additional semantic checks
    const errors: string[] = [];
    const nodeIds = new Set(result.data.nodes.map((n) => n.id));
    for (const edge of result.data.edges) {
      if (!nodeIds.has(edge.source)) {
        errors.push(`Edge ${edge.id}: source '${edge.source}' does not exist in nodes`);
      }
      if (!nodeIds.has(edge.target)) {
        errors.push(`Edge ${edge.id}: target '${edge.target}' does not exist in nodes`);
      }
    }
    if (errors.length > 0) {
      return { valid: false, errors };
    }
    return { valid: true, data: result.data, errors: [] };
  }
  return {
    valid: false,
    errors: result.error.errors.map((e) => `${e.path.join('.')}: ${e.message}`),
  };
}
