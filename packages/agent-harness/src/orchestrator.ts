import type { ReleasePackage } from '@harness/contracts';
import crypto from 'node:crypto';
import { LocalArtifactStore } from './artifact-store.js';
import { GateRunner, type GateId } from './gate-runner.js';
import { PolicyEngine } from './policy-engine.js';

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

// Internal minimal types for mock execution (avoids strict AgentRun schema requirements)
interface MockAgentInput {
  agentLabel: string;
  inputArtifactIds: string[];
}

interface MockAgentOutput {
  agentLabel: string;
  status: 'completed' | 'failed';
  artifactIds: string[];
  error?: string;
}

type MockAdapterFn = (input: MockAgentInput, onOutput?: (line: string) => void) => Promise<MockAgentOutput>;

// ─── Workflow Events ────────────────────────────────────────────────────────────

export type StepStatus = 'pending' | 'running' | 'completed' | 'failed';

export interface StepState {
  index: number;
  name: string;
  label: string;
  status: StepStatus;
  agentLabel?: string;
  startedAt?: string;
  completedAt?: string;
  artifactIds: string[];
  error?: string;
}

export type WorkflowEventType =
  | 'step:started'
  | 'step:completed'
  | 'step:failed'
  | 'gate:opened'
  | 'gate:approved'
  | 'gate:rejected'
  | 'agent:output'
  | 'run:completed'
  | 'run:failed';

export interface WorkflowEvent {
  type: WorkflowEventType;
  runId: string;
  stepIndex?: number;
  stepName?: string;
  message?: string;
  payload?: Record<string, unknown>;
  timestamp: string;
}

export type EventListener = (event: WorkflowEvent) => void;

// ─── Run State ─────────────────────────────────────────────────────────────────

export interface HarnessRunState {
  runId: string;
  status: 'running' | 'waiting-gate' | 'completed' | 'failed';
  steps: StepState[];
  gateStatus?: 'open' | 'approved' | 'rejected';
  gateDescription?: string;
  artifactIds: string[];
  completedAt?: string;
  error?: string;
}

// ─── Orchestrator ──────────────────────────────────────────────────────────────

export interface OrchestratorConfig {
  repoRoot: string;
  artifactStoreRoot?: string;
  autoApprove?: boolean;
  onEvent?: EventListener;
}

/** The 5 steps of the minimal Harness pipeline */
const PIPELINE_STEPS = [
  { index: 1, name: 'normalize', label: 'Normalize Requirement', agentLabel: 'requirement-normalizer' },
  { index: 2, name: 'spec',      label: 'Generate Spec',         agentLabel: 'product-spec' },
  { index: 3, name: 'code',      label: 'Generate Code',         agentLabel: 'codex-canvas' },
  { index: 4, name: 'test',      label: 'Run Tests',             agentLabel: 'gemini-test' },
  { index: 5, name: 'release',   label: 'Build Release',         agentLabel: 'release' },
] as const;

export class HarnessOrchestrator {
  private artifactStore: LocalArtifactStore;
  private gateRunner: GateRunner;
  private policyEngine: PolicyEngine;
  private config: OrchestratorConfig;
  private runs = new Map<string, HarnessRunState>();
  private mockFn: MockAdapterFn;

  constructor(config: OrchestratorConfig) {
    this.config = config;
    this.artifactStore = new LocalArtifactStore({
      localRoot: config.artifactStoreRoot ?? `${config.repoRoot}/.harness-artifacts`,
    });
    this.gateRunner = new GateRunner({
      autoApprove: config.autoApprove ?? false,
      autoApproveDelayMs: config.autoApprove ? 200 : 0,
    });
    this.policyEngine = new PolicyEngine(config.repoRoot);
    // Simple mock function — wraps a delay and returns fixture-like output
    this.mockFn = async (input: MockAgentInput, onOutput?: (line: string) => void): Promise<MockAgentOutput> => {
      await sleep(500);
      onOutput?.(`[${input.agentLabel}] Processing ${input.inputArtifactIds.length} input artifacts...`);
      await sleep(300);
      onOutput?.(`[${input.agentLabel}] Task completed.`);
      return { agentLabel: input.agentLabel, status: 'completed', artifactIds: [] };
    };
  }

  /** Start a run. Returns runId immediately; pipeline runs in background. */
  startRun(rawRequest: string): string {
    const runId = `run-${Date.now()}-${crypto.randomBytes(3).toString('hex')}`;

    const state: HarnessRunState = {
      runId,
      status: 'running',
      steps: PIPELINE_STEPS.map((s) => ({
        index: s.index,
        name: s.name,
        label: s.label,
        status: 'pending' as StepStatus,
        agentLabel: s.agentLabel,
        artifactIds: [],
      })),
      artifactIds: [],
    };
    this.runs.set(runId, state);

    // Run pipeline asynchronously (don't await here)
    this.runPipeline(runId, rawRequest, state).catch((err) => {
      state.status = 'failed';
      state.error = err instanceof Error ? err.message : String(err);
    });

    return runId;
  }

  getRunState(runId: string): HarnessRunState | undefined {
    return this.runs.get(runId);
  }

  /** Submit a human gate decision */
  submitGateDecision(
    runId: string,
    decision: 'approved' | 'rejected',
    decidedBy = 'human',
    reason?: string,
  ): void {
    const instanceId = `${runId}-product-owner-approval`;
    this.gateRunner.submitDecision(instanceId, {
      decision,
      decidedBy,
      ...(reason !== undefined ? { rejectionReason: reason } : {}),
    });
  }

  // ─── Pipeline ─────────────────────────────────────────────────────────────────

  private async runPipeline(
    runId: string,
    rawRequest: string,
    state: HarnessRunState,
  ): Promise<void> {
    try {
      // Step 1: Normalize
      await this.runStep(state, 'normalize', async (step) => {
        const reqPkg = this.buildRequirementPackage(rawRequest, runId);
        const { artifactId } = await this.artifactStore.write(
          JSON.stringify(reqPkg, null, 2),
          { type: 'requirement', producedBy: 'normalize', runId, filename: 'requirement_package.json' },
        );
        step.artifactIds.push(artifactId);
        state.artifactIds.push(artifactId);
      });

      // Step 2: Spec (agent)
      await this.runStep(state, 'spec', async (step) => {
        await this.mockFn(
          { agentLabel: 'product-spec', inputArtifactIds: state.artifactIds },
          (line) => this.emit({ type: 'agent:output', runId, stepName: 'spec', message: line, timestamp: new Date().toISOString() }),
        );
        const { artifactId } = await this.artifactStore.write(
          JSON.stringify({ type: 'prd', agent: 'product-spec', runId }, null, 2),
          { type: 'spec', producedBy: 'product-spec', runId, filename: 'prd.json' },
        );
        step.artifactIds.push(artifactId);
        state.artifactIds.push(artifactId);
      });

      // ── GATE: Product Owner confirms Spec ─────────────────────────────────────
      state.status = 'waiting-gate';
      state.gateStatus = 'open';
      state.gateDescription = 'Does the generated spec accurately reflect your requirements? Approve to continue.';
      this.emit({ type: 'gate:opened', runId, message: state.gateDescription, timestamp: new Date().toISOString() });

      const gateDecision = await this.gateRunner.openAndWait(
        runId,
        'product-owner-approval' as GateId,
        state.gateDescription,
        state.artifactIds,
      );

      if (gateDecision.decision === 'rejected') {
        state.gateStatus = 'rejected';
        state.status = 'failed';
        state.error = `Gate rejected: ${gateDecision.rejectionReason ?? 'No reason given'}`;
        this.emit({ type: 'gate:rejected', runId, message: state.error, timestamp: new Date().toISOString() });
        return;
      }

      state.gateStatus = 'approved';
      state.status = 'running';
      this.emit({ type: 'gate:approved', runId, timestamp: new Date().toISOString() });

      // Step 3: Code (agent)
      await this.runStep(state, 'code', async (step) => {
        await this.mockFn(
          { agentLabel: 'codex-canvas', inputArtifactIds: state.artifactIds },
          (line) => this.emit({ type: 'agent:output', runId, stepName: 'code', message: line, timestamp: new Date().toISOString() }),
        );
        const { artifactId } = await this.artifactStore.write(
          JSON.stringify({ type: 'patch', agent: 'codex-canvas', runId }, null, 2),
          { type: 'patch', producedBy: 'codex-canvas', runId, filename: 'code.patch.json' },
        );
        step.artifactIds.push(artifactId);
        state.artifactIds.push(artifactId);
      });

      // Step 4: Test (agent)
      await this.runStep(state, 'test', async (step) => {
        await this.mockFn(
          { agentLabel: 'gemini-test', inputArtifactIds: state.artifactIds },
          (line) => this.emit({ type: 'agent:output', runId, stepName: 'test', message: line, timestamp: new Date().toISOString() }),
        );
        const { artifactId } = await this.artifactStore.write(
          JSON.stringify({ type: 'test-report', agent: 'gemini-test', runId, passed: true }, null, 2),
          { type: 'report', producedBy: 'gemini-test', runId, filename: 'test_report.json' },
        );
        step.artifactIds.push(artifactId);
        state.artifactIds.push(artifactId);
      });

      // Step 5: Release
      await this.runStep(state, 'release', async (step) => {
        const release = this.buildReleasePackage(runId, state);
        const { artifactId } = await this.artifactStore.write(
          JSON.stringify(release, null, 2),
          { type: 'release', producedBy: 'release', runId, filename: 'release_package.json' },
        );
        step.artifactIds.push(artifactId);
        state.artifactIds.push(artifactId);
      });

      state.status = 'completed';
      state.completedAt = new Date().toISOString();
      this.emit({ type: 'run:completed', runId, timestamp: new Date().toISOString() });

    } catch (err) {
      state.status = 'failed';
      state.error = err instanceof Error ? err.message : String(err);
      state.completedAt = new Date().toISOString();
      this.emit({ type: 'run:failed', runId, message: state.error, timestamp: new Date().toISOString() });
    }
  }

  private async runStep(
    state: HarnessRunState,
    stepName: string,
    fn: (step: StepState) => Promise<void>,
  ): Promise<void> {
    const step = state.steps.find((s) => s.name === stepName);
    if (!step) throw new Error(`Unknown step: ${stepName}`);

    step.status = 'running';
    step.startedAt = new Date().toISOString();
    this.emit({ type: 'step:started', runId: state.runId, stepIndex: step.index, stepName, timestamp: new Date().toISOString() });

    try {
      await fn(step);
      step.status = 'completed';
      step.completedAt = new Date().toISOString();
      this.emit({ type: 'step:completed', runId: state.runId, stepIndex: step.index, stepName, timestamp: new Date().toISOString() });
    } catch (err) {
      step.status = 'failed';
      step.error = err instanceof Error ? err.message : String(err);
      step.completedAt = new Date().toISOString();
      this.emit({ type: 'step:failed', runId: state.runId, stepIndex: step.index, stepName, message: step.error, timestamp: new Date().toISOString() });
      throw err;
    }
  }

  private buildRequirementPackage(rawRequest: string, runId: string): Record<string, unknown> {
    const now = new Date().toISOString();
    // Minimal mock requirement object (stored as JSON artifact, not strictly validated)
    return {
      schema_version: 1,
      id: `req-${runId}-v1`,
      version: 1,
      raw_request: rawRequest,
      product_goal: rawRequest.substring(0, 120),
      created_at: now,
      created_by: 'orchestrator',
    };
  }

  private buildReleasePackage(runId: string, state: HarnessRunState): Record<string, unknown> {
    // Return a simplified release record (not strictly typed to avoid schema complexity)
    const now = new Date().toISOString();
    const approvals = this.gateRunner.getApprovalLog(runId);
    return {
      id: `release-${runId}`,
      status: 'passed',
      run_id: runId,
      completed_steps: state.steps.filter((s) => s.status === 'completed').length,
      total_steps: 5,
      human_approvals: approvals,
      artifact_ids: state.artifactIds,
      requirement_hash: `sha256:${crypto.randomBytes(16).toString('hex')}`,
      output_hash: `sha256:${crypto.randomBytes(16).toString('hex')}`,
      created_at: now,
    };
  }

  private emit(event: WorkflowEvent): void {
    try { this.config.onEvent?.(event); } catch { /* never crash */ }
  }
}
