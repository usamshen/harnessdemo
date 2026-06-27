/**
 * @harness/contracts — Public API
 *
 * Contract-first schemas for the BoardX Agent Harness Demo.
 * All agents communicate exclusively through these validated contracts.
 *
 * ARCHITECTURE PRINCIPLE:
 *   Agent not directly cooperate — artifacts cooperate.
 *   The Harness is the only scheduler, permission controller,
 *   state owner, and merge authority.
 */

// ── Requirement Package ────────────────────────────────────────────────────────
export {
  RequirementPackageSchema,
  UserNeedSchema,
  AcceptanceCriterionSchema,
  FunctionalRequirementSchema,
  TargetStackSchema,
  NonFunctionalRequirementsSchema,
  SuccessCriterionSchema,
  validateRequirementPackage,
} from './requirement.schema.js';

export type {
  RequirementPackage,
  FunctionalRequirement,
  AcceptanceCriterion,
  SuccessCriterion,
  TargetStack,
  UserNeed,
} from './requirement.schema.js';

// ── Release Package ────────────────────────────────────────────────────────────
export {
  ReleasePackageSchema,
  FailedReleasePackageSchema,
  HumanApprovalSchema,
  GateTypeSchema,
  VerificationSuiteSchema,
  WorkflowTraceSchema,
  AgentRunSummarySchema,
  ReproducibilitySchema,
  GeneratedCapabilitiesSchema,
  VerificationResultSchema,
  ReleasePackageStatusSchema,
  validateReleasePackage,
} from './release.schema.js';

export type {
  ReleasePackage,
  FailedReleasePackage,
  HumanApproval,
  GateType,
  VerificationSuite,
  WorkflowTrace,
  AgentRunSummary,
  ReproducibilityRecord,
  GeneratedCapabilities,
} from './release.schema.js';

// ── Agent Run Contract ─────────────────────────────────────────────────────────
export {
  AgentRunSchema,
  AgentRunResultSchema,
  AgentTypeSchema,
  AgentExecutorSchema,
  AgentStatusSchema,
  AllowedToolSchema,
  ExitCriterionSchema,
  validateAgentRun,
} from './agent-run.schema.js';

export type {
  AgentRun,
  AgentRunResult,
  AgentType,
  AgentExecutor,
  AgentStatus,
  AllowedTool,
} from './agent-run.schema.js';

// ── Artifact ───────────────────────────────────────────────────────────────────
export {
  ArtifactSchema,
  ArtifactTypeSchema,
  ArtifactValidationSchema,
  validateArtifact,
} from './artifact.schema.js';

export type {
  Artifact,
  ArtifactType,
  ArtifactValidation,
  ArtifactStoreContract,
} from './artifact.schema.js';

// ── Canvas Commands ────────────────────────────────────────────────────────────
export {
  CanvasCommandSchema,
  CanvasCommandBatchSchema,
  CreateFrameCommandSchema,
  CreateStickyCommandSchema,
  ConnectCommandSchema,
  SetLabelCommandSchema,
  DeleteObjectCommandSchema,
  ConnectorRelationSchema,
  StickyColorSchema,
  validateCanvasCommandBatch,
  checkDuplicateIds,
} from './canvas-command.schema.js';

export type {
  CanvasCommand,
  CanvasCommandBatch,
  CreateFrameCommand,
  CreateStickyCommand,
  ConnectCommand,
  SetLabelCommand,
  DeleteObjectCommand,
  ConnectorRelation,
  StickyColor,
} from './canvas-command.schema.js';

// ── Graph ──────────────────────────────────────────────────────────────────────
export {
  GraphSchema,
  GraphNodeSchema,
  GraphEdgeSchema,
  NodeTypeSchema,
  NodeStatusSchema,
  EdgeTypeSchema,
  AgentExecutorTypeSchema,
  validateGraph,
} from './graph.schema.js';

export type {
  Graph,
  GraphNode,
  GraphEdge,
  NodeType,
  NodeStatus,
  EdgeType,
} from './graph.schema.js';
