/**
 * Agent Adapter Interface
 *
 * ARCHITECTURE PRINCIPLE (docs/03-agentic-architecture.md §3):
 *   - All agent executors implement this single interface
 *   - The Harness calls adapters; adapters never call the Harness back
 *   - Adapters are stateless workers; state lives in the ArtifactStore
 *
 * Resolves: types.ts for F-2006 (mock-adapter)
 */

import type { AgentRun, AgentRunResult } from '@harness/contracts';

/**
 * An AgentAdapter wraps one AI executor (Gemini CLI, Claude Code, Codex, or Mock).
 * It takes an AgentRun specification and returns an AgentRunResult.
 *
 * The adapter is responsible for:
 * 1. Running the underlying executor process/API
 * 2. Streaming output (if supported)
 * 3. Capturing all file changes as a patch
 * 4. Returning the structured AgentRunResult
 *
 * The adapter is NOT responsible for:
 * - Policy enforcement (done by PolicyEngine before/after execution)
 * - Artifact storage (done by ArtifactStore)
 * - Gate handling (done by GateRunner)
 */
export interface AgentAdapter {
  /**
   * The executor type this adapter implements.
   * Must match the AgentRun.executor field.
   */
  readonly executorType: string;

  /**
   * Execute a single agent run.
   * The adapter should be pure: same inputs → deterministic structure
   * (content may vary unless using mock adapter).
   */
  execute(run: AgentRun, options?: AgentAdapterOptions): Promise<AgentRunResult>;

  /**
   * Check if this executor is available on the current system.
   * Returns false if the required CLI / API is not installed.
   */
  isAvailable(): Promise<boolean>;
}

export interface AgentAdapterOptions {
  /**
   * Callback invoked with streaming output lines (for UI progress display).
   */
  onOutput?: (line: string) => void;

  /**
   * Abort signal. If triggered, the execution should be cancelled.
   */
  signal?: AbortSignal;

  /**
   * Working directory for the agent (defaults to repo root).
   */
  cwd?: string;
}
