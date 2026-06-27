/**
 * Agent Run Contract Schema
 *
 * Every agent execution is governed by an AgentRun contract.
 * The policy engine enforces allowed_paths, denied_paths, and allowed_tools
 * as HARD constraints — not soft prompt instructions.
 *
 * INVARIANT: No agent may run without a validated AgentRun contract
 * that has been approved by the Harness policy engine.
 */

import { z } from 'zod';

// ─── Agent Types ───────────────────────────────────────────────────────────────

export const AgentTypeSchema = z.enum([
  'requirement-normalizer',
  'product-spec',
  'architect',
  'task-planner',
  'context-builder',
  'codex-frontend',
  'codex-canvas',
  'claude-review',
  'gemini-test',
  'integration',
  'qa-eval',
  'release',
  'mock',
]);

export const AgentExecutorSchema = z.enum([
  'codex',
  'claude-code',
  'gemini',
  'mock',
  'internal',
]);

export const AgentStatusSchema = z.enum([
  'pending',
  'compiling_context',
  'running',
  'generating_output',
  'validating',
  'awaiting_approval',
  'approved',
  'rejected',
  'committing',
  'completed',
  'failed',
]);

// ─── Tool Constraints ──────────────────────────────────────────────────────────

export const AllowedToolSchema = z.enum([
  'read_file',
  'write_file',
  'shell_test',
  'git_diff',
  'git_status',
  'pnpm_install',
  'pnpm_lint',
  'pnpm_typecheck',
  'pnpm_test',
  'pnpm_build',
  'search_codebase',
  'read_artifact',
  'write_artifact',
]);

export const DeniedCommandPatternSchema = z.string();

// ─── Exit Criteria ─────────────────────────────────────────────────────────────

export const ExitCriterionSchema = z.object({
  description: z.string(),
  automated_check: z.string().optional(),
});

// ─── Main Schema ───────────────────────────────────────────────────────────────

export const AgentRunSchema = z.object({
  id: z.string().regex(/^run-[a-z0-9-]+-\d{3}$/, 'Must be in format run-<slug>-NNN'),
  workflow_run_id: z.string(),
  requirement_id: z.string(),
  task_id: z.string(),

  agent_type: AgentTypeSchema,
  executor: AgentExecutorSchema,
  role_description: z.string(),

  /**
   * Input artifacts required by this agent run.
   * Agent must not act on context outside this list.
   */
  input_artifacts: z.array(z.string()).min(1),

  /**
   * File paths this agent is allowed to write.
   * Glob patterns. Enforced by policy engine, NOT by prompt.
   */
  allowed_paths: z.array(z.string()),

  /**
   * File paths this agent is explicitly denied from touching.
   * Takes precedence over allowed_paths.
   */
  denied_paths: z.array(z.string()),

  allowed_tools: z.array(AllowedToolSchema),
  denied_command_patterns: z.array(DeniedCommandPatternSchema),

  /**
   * Artifacts that MUST be present in the output for the run to be valid.
   */
  required_outputs: z.array(z.string()).min(1),

  exit_criteria: z.array(ExitCriterionSchema).min(1),

  /**
   * Hard resource limits enforced by the Harness.
   */
  limits: z.object({
    max_iterations: z.number().int().positive().default(5),
    max_tokens: z.number().int().positive().optional(),
    timeout_ms: z.number().int().positive().default(300_000),
  }),

  created_at: z.string().datetime(),
});

export const AgentRunResultSchema = z.object({
  run_id: z.string(),
  status: AgentStatusSchema,
  output_artifact_ids: z.array(z.string()),
  validation_passed: z.boolean(),
  validation_errors: z.array(z.string()),
  iterations_used: z.number().int().nonnegative(),
  tokens_used: z.number().int().nonnegative().optional(),
  started_at: z.string().datetime(),
  completed_at: z.string().datetime().optional(),
  error: z.string().optional(),
});

// ─── Types ─────────────────────────────────────────────────────────────────────

export type AgentType = z.infer<typeof AgentTypeSchema>;
export type AgentExecutor = z.infer<typeof AgentExecutorSchema>;
export type AgentStatus = z.infer<typeof AgentStatusSchema>;
export type AgentRun = z.infer<typeof AgentRunSchema>;
export type AgentRunResult = z.infer<typeof AgentRunResultSchema>;
export type AllowedTool = z.infer<typeof AllowedToolSchema>;

// ─── Validation ────────────────────────────────────────────────────────────────

export function validateAgentRun(raw: unknown): {
  valid: boolean;
  data?: AgentRun;
  errors: string[];
} {
  const result = AgentRunSchema.safeParse(raw);
  if (result.success) {
    return { valid: true, data: result.data, errors: [] };
  }
  return {
    valid: false,
    errors: result.error.errors.map((e) => `${e.path.join('.')}: ${e.message}`),
  };
}
