/**
 * Mock Adapter — deterministic Replay Mode executor (simplified demo version)
 *
 * Uses simple internal types instead of strict AgentRun schema,
 * for maximum flexibility in demo context.
 *
 * Resolves: F-2003
 */

import type { AgentAdapterOptions } from './types.js';
import fs from 'node:fs/promises';
import path from 'node:path';

export interface MockAdapterConfig {
  fixturesDir?: string;
  delayMs?: number;
  simulateFailure?: boolean;
  failureReason?: string;
}

// Simple input/output for mock (not strict schema types)
export interface MockRunInput {
  runId: string;
  agentLabel: string;
  inputArtifactIds?: string[];
  [key: string]: unknown;
}

export interface MockRunOutput {
  runId: string;
  agentLabel: string;
  status: 'completed' | 'failed';
  outputArtifactIds: string[];
  startedAt: string;
  completedAt: string;
  error?: string;
  outputSummary?: string;
}

export class MockAdapter {
  readonly executorType = 'mock';

  private fixturesDir: string;
  private delayMs: number;
  private simulateFailure: boolean;
  private failureReason: string;

  constructor(config: MockAdapterConfig = {}) {
    this.fixturesDir = path.resolve(config.fixturesDir ?? 'demo/fixtures');
    this.delayMs = config.delayMs ?? 0;
    this.simulateFailure = config.simulateFailure ?? false;
    this.failureReason = config.failureReason ?? 'Simulated failure (mock adapter)';
  }

  async isAvailable(): Promise<boolean> {
    return true;
  }

  async execute(
    run: MockRunInput,
    options?: AgentAdapterOptions,
  ): Promise<MockRunOutput> {
    const startedAt = new Date().toISOString();
    const agentLabel = run.agentLabel ?? String(run['agent_type'] ?? 'unknown');

    if (this.delayMs > 0) {
      await this.sleep(this.delayMs, options?.signal);
    }

    if (this.simulateFailure) {
      return {
        runId: String(run.runId ?? run['run_id'] ?? 'unknown'),
        agentLabel,
        status: 'failed',
        outputArtifactIds: [],
        startedAt,
        completedAt: new Date().toISOString(),
        error: this.failureReason,
      };
    }

    const fixtureContent = await this.loadFixture(agentLabel);

    if (options?.onOutput) {
      options.onOutput(`[mock-adapter] Loading fixture for ${agentLabel}...`);
      const lines = fixtureContent.split('\n');
      for (const line of lines.slice(0, 5)) {
        if (line.trim()) options.onOutput(line);
      }
      if (lines.length > 5) {
        options.onOutput(`... (${lines.length - 5} more lines)`);
      }
    }

    return {
      runId: String(run.runId ?? run['run_id'] ?? 'unknown'),
      agentLabel,
      status: 'completed',
      outputArtifactIds: [],
      startedAt,
      completedAt: new Date().toISOString(),
      outputSummary: `Mock output loaded from fixtures/${agentLabel}/`,
    };
  }

  private async loadFixture(agentLabel: string): Promise<string> {
    const agentDir = path.join(this.fixturesDir, agentLabel);
    const candidates = [
      path.join(agentDir, 'output.json'),
      path.join(agentDir, 'output.txt'),
      path.join(agentDir, 'output.md'),
    ];

    for (const candidate of candidates) {
      try {
        return await fs.readFile(candidate, 'utf8');
      } catch { /* try next */ }
    }

    return JSON.stringify({
      mock: true,
      agentLabel,
      note: `No fixture found at ${agentDir}. Create output.json to customize.`,
    }, null, 2);
  }

  private sleep(ms: number, signal?: AbortSignal): Promise<void> {
    return new Promise((resolve, reject) => {
      const timeout = setTimeout(resolve, ms);
      signal?.addEventListener('abort', () => {
        clearTimeout(timeout);
        reject(new Error('Aborted'));
      });
    });
  }
}
