/**
 * Release Package Schema
 *
 * The strict, machine-readable output of the BoardX Agent Harness.
 * A ReleasePackage is the "proof" that a RequirementPackage has been
 * implemented, verified, and approved.
 *
 * INVARIANT: A ReleasePackage with status:'passed' MUST have at least
 * one human_approval entry and all verification checks passing.
 */

import { z } from 'zod';

// ─── Verification Results ──────────────────────────────────────────────────────

export const VerificationResultSchema = z.enum([
  'passed',
  'failed',
  'skipped',
  'not_run',
]);

export const VerificationSuiteSchema = z.object({
  lint: VerificationResultSchema,
  typecheck: VerificationResultSchema,
  unit_tests: VerificationResultSchema,
  integration_tests: VerificationResultSchema,
  e2e_tests: VerificationResultSchema,
  architecture_rules: VerificationResultSchema,
  acceptance_eval: VerificationResultSchema,
  security_scan: VerificationResultSchema.optional(),
});

// ─── Human Approvals ───────────────────────────────────────────────────────────

export const GateTypeSchema = z.enum([
  'product-owner-approval',
  'architect-approval',
  'review-approval',
  'final-release-approval',
]);

export const HumanApprovalSchema = z.object({
  gate: GateTypeSchema,
  approved_by: z.string(),
  role: z.string(),
  comment: z.string().optional(),
  timestamp: z.string().datetime(),
});

// ─── Reproducibility ───────────────────────────────────────────────────────────

export const ReproducibilitySchema = z.object({
  /**
   * SHA-256 of the RequirementPackage content (canonical JSON).
   * Same requirement + same context → same output (in Replay Mode).
   */
  requirement_hash: z.string(),
  context_snapshot_hash: z.string(),
  toolchain_lock_hash: z.string(),
  prompt_pack_hash: z.string(),
  output_artifact_hash: z.string(),
});

// ─── Trace ─────────────────────────────────────────────────────────────────────

export const AgentRunSummarySchema = z.object({
  agent: z.string(),
  executor: z.enum(['codex', 'claude-code', 'gemini', 'mock', 'internal']),
  task_id: z.string(),
  input_artifact_ids: z.array(z.string()),
  output_artifact_ids: z.array(z.string()),
  status: z.enum(['completed', 'failed', 'rejected']),
  iterations_used: z.number().int().nonnegative(),
  tokens_used: z.number().int().nonnegative().optional(),
  started_at: z.string().datetime(),
  completed_at: z.string().datetime().optional(),
});

export const WorkflowTraceSchema = z.object({
  workflow_run_id: z.string(),
  temporal_run_id: z.string().optional(),
  agent_runs: z.array(AgentRunSummarySchema),
  total_duration_ms: z.number().int().nonnegative(),
  total_tokens_used: z.number().int().nonnegative().optional(),
});

// ─── Generated Capabilities ────────────────────────────────────────────────────

export const GeneratedCapabilitiesSchema = z.object({
  canvas_commands: z
    .object({
      schema_version: z.string(),
      command_count: z.number().int().nonnegative(),
      frame_count: z.number().int().nonnegative(),
      sticky_count: z.number().int().nonnegative(),
      connector_count: z.number().int().nonnegative(),
    })
    .optional(),
  graph_runtime: z
    .object({
      node_count: z.number().int().nonnegative(),
      edge_count: z.number().int().nonnegative(),
      adapter: z.literal('react-flow'),
    })
    .optional(),
  agent_runtime: z
    .object({
      framework: z.literal('langgraph'),
      model_routing: z.literal('litellm-compatible'),
    })
    .optional(),
});

// ─── Main Schema ───────────────────────────────────────────────────────────────

export const ReleasePackageStatusSchema = z.enum(['passed', 'failed', 'partial']);

export const ReleasePackageSchema = z.object({
  id: z.string().regex(/^rel-[a-z0-9-]+-v\d+$/, 'Must be in format rel-<slug>-v<N>'),
  requirement_id: z.string(),
  status: ReleasePackageStatusSchema,

  source: z.object({
    repo: z.string(),
    base_commit: z.string().length(7).or(z.string().length(40)),
    final_commit: z.string().length(7).or(z.string().length(40)),
    branch: z.string(),
    pull_request_url: z.string().url().optional(),
  }),

  runnable_artifacts: z.object({
    dev_command: z.string(),
    test_command: z.string(),
    docker_compose: z.string().optional(),
    preview_url: z.string().url().optional(),
  }),

  generated_capabilities: GeneratedCapabilitiesSchema,

  verification: VerificationSuiteSchema,

  /**
   * INVARIANT: If status is 'passed', human_approvals must have at least
   * one 'final-release-approval' entry.
   */
  human_approvals: z.array(HumanApprovalSchema),

  reproducibility: ReproducibilitySchema,

  trace: WorkflowTraceSchema,

  created_at: z.string().datetime(),
  created_by: z.literal('boardx-agent-harness'),
}).superRefine((data, ctx) => {
  if (data.status === 'passed') {
    const hasFinalApproval = data.human_approvals.some(
      (a) => a.gate === 'final-release-approval',
    );
    if (!hasFinalApproval) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: 'A passed release must have a final-release-approval entry',
        path: ['human_approvals'],
      });
    }
    const failedChecks = Object.entries(data.verification)
      .filter(([, v]) => v === 'failed')
      .map(([k]) => k);
    if (failedChecks.length > 0) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: `Status 'passed' but these checks failed: ${failedChecks.join(', ')}`,
        path: ['verification'],
      });
    }
  }
});

// ─── Failed Release (returned when workflow cannot produce a valid release) ────

export const FailedReleasePackageSchema = z.object({
  id: z.string(),
  requirement_id: z.string(),
  status: z.literal('failed'),
  failure_reason: z.string(),
  failed_at_step: z.number().int().nonnegative(),
  partial_trace: WorkflowTraceSchema.partial(),
  created_at: z.string().datetime(),
});

// ─── Types ─────────────────────────────────────────────────────────────────────

export type ReleasePackage = z.infer<typeof ReleasePackageSchema>;
export type FailedReleasePackage = z.infer<typeof FailedReleasePackageSchema>;
export type HumanApproval = z.infer<typeof HumanApprovalSchema>;
export type GateType = z.infer<typeof GateTypeSchema>;
export type VerificationSuite = z.infer<typeof VerificationSuiteSchema>;
export type WorkflowTrace = z.infer<typeof WorkflowTraceSchema>;
export type AgentRunSummary = z.infer<typeof AgentRunSummarySchema>;
export type ReproducibilityRecord = z.infer<typeof ReproducibilitySchema>;
export type GeneratedCapabilities = z.infer<typeof GeneratedCapabilitiesSchema>;

// ─── Validation ────────────────────────────────────────────────────────────────

export function validateReleasePackage(raw: unknown): {
  valid: boolean;
  data?: ReleasePackage;
  errors: string[];
} {
  const result = ReleasePackageSchema.safeParse(raw);
  if (result.success) {
    return { valid: true, data: result.data, errors: [] };
  }
  return {
    valid: false,
    errors: result.error.errors.map((e) => `${e.path.join('.')}: ${e.message}`),
  };
}
