/**
 * Requirement Package Schema
 *
 * The strict, machine-readable input to the BoardX Agent Harness.
 * Natural language raw_request is compiled into this structured contract.
 *
 * INVARIANT: No agent may begin implementation without a validated
 * RequirementPackage that has passed Product Owner approval.
 */

import { z } from 'zod';

// ─── Primitive ─────────────────────────────────────────────────────────────────

export const UserNeedSchema = z.object({
  id: z.string(),
  role: z.string(),
  needs: z.array(z.string()).min(1),
});

export const AcceptanceCriterionSchema = z.object({
  given: z.string(),
  when: z.string(),
  then: z.string(),
});

export const FunctionalRequirementSchema = z.object({
  id: z.string().regex(/^FR-\d{3}$/, 'Must be in format FR-XXX'),
  statement: z.string().min(10),
  acceptance: z.array(AcceptanceCriterionSchema).min(1),
});

export const TargetStackSchema = z.object({
  frontend: z.array(z.string()),
  canvas: z.array(z.string()),
  graph: z.array(z.string()),
  collaboration: z.array(z.string()),
  ai: z.array(z.string()),
  ontology: z.array(z.string()),
  semantic_search: z.array(z.string()),
  file_context: z.array(z.string()),
  cache_queue: z.array(z.string()),
  workflow: z.array(z.string()),
});

export const NonFunctionalRequirementsSchema = z.object({
  deterministic_build: z.boolean(),
  max_agent_iterations: z.number().int().positive(),
  test_required: z.boolean(),
  human_approval_required: z.array(z.string()),
});

export const SuccessCriterionSchema = z.object({
  id: z.string(),
  description: z.string(),
  automated: z.boolean(),
  command: z.string().optional(),
  assertion: z.string().optional(),
});

// ─── Main Schema ───────────────────────────────────────────────────────────────

export const RequirementPackageSchema = z.object({
  /**
   * Unique, versioned identifier. Format: req-<slug>-v<N>
   * Changing any content field requires a version bump.
   */
  id: z.string().regex(/^req-[a-z0-9-]+-v\d+$/, 'Must be in format req-<slug>-v<N>'),
  version: z.number().int().positive(),
  schema_version: z.literal(1),

  /**
   * Raw natural language input from the human.
   * This is the "source" — not what agents act on.
   */
  raw_request: z.string().min(20),

  product_goal: z.object({
    one_sentence: z.string().min(10).max(200),
    business_value: z.string().min(10),
  }),

  users: z.array(UserNeedSchema).min(1),

  functional_requirements: z.array(FunctionalRequirementSchema).min(1),

  non_functional_requirements: NonFunctionalRequirementsSchema,

  target_stack: TargetStackSchema,

  success_criteria: z.array(SuccessCriterionSchema).min(1),

  /**
   * SHA-256 of the canonical JSON serialization of this document.
   * Set by the Harness after normalization; agents must not modify it.
   */
  content_hash: z.string().optional(),

  created_at: z.string().datetime(),
  created_by: z.string(),
});

// ─── Types ─────────────────────────────────────────────────────────────────────

export type RequirementPackage = z.infer<typeof RequirementPackageSchema>;
export type FunctionalRequirement = z.infer<typeof FunctionalRequirementSchema>;
export type AcceptanceCriterion = z.infer<typeof AcceptanceCriterionSchema>;
export type SuccessCriterion = z.infer<typeof SuccessCriterionSchema>;
export type TargetStack = z.infer<typeof TargetStackSchema>;
export type UserNeed = z.infer<typeof UserNeedSchema>;

// ─── Validation ────────────────────────────────────────────────────────────────

export function validateRequirementPackage(raw: unknown): {
  valid: boolean;
  data?: RequirementPackage;
  errors: string[];
} {
  const result = RequirementPackageSchema.safeParse(raw);
  if (result.success) {
    return { valid: true, data: result.data, errors: [] };
  }
  return {
    valid: false,
    errors: result.error.errors.map((e) => `${e.path.join('.')}: ${e.message}`),
  };
}
