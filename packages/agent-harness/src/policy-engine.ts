/**
 * Policy Engine — 硬边界执行器
 *
 * ARCHITECTURE PRINCIPLE (docs/03-agentic-architecture.md §6):
 *   - Prompt 是软边界（告诉 agent 应该做什么）
 *   - Policy Engine 是硬边界（强制验证，违反即拒绝）
 *   - 不依赖 agent "听话"，依赖系统强制约束
 *
 * 三类检查：
 *   1. 文件系统边界（允许/禁止路径）
 *   2. 命令执行限制（允许/禁止命令前缀）
 *   3. 网络访问限制（保留扩展点）
 *
 * Resolves: F-2002
 */

import type { AgentType } from '@harness/contracts';
import path from 'node:path';
import { minimatch } from 'minimatch';

// ─── Policy Definition ─────────────────────────────────────────────────────────

export interface AgentPolicy {
  /** Agent type that owns this policy */
  agentType: AgentType;

  /** Glob patterns for files this agent is allowed to write */
  allowedWritePaths: string[];

  /** Glob patterns explicitly denied (takes precedence over allowed) */
  deniedPaths: string[];

  /** Command prefixes this agent is allowed to execute */
  allowedCommands: string[];

  /** Command prefixes explicitly denied */
  deniedCommands: string[];
}

// ─── Policy Violation ──────────────────────────────────────────────────────────

export interface PolicyViolation {
  type: 'filesystem' | 'command' | 'network';
  agentType: AgentType;
  attempted: string;
  reason: string;
  /** ISO timestamp when violation was detected */
  detectedAt: string;
}

// ─── Policy Check Result ───────────────────────────────────────────────────────

export interface PolicyCheckResult {
  allowed: boolean;
  violations: PolicyViolation[];
}

// ─── Default Policies (from docs/03-agentic-architecture.md) ──────────────────

export const DEFAULT_POLICIES: Record<string, AgentPolicy> = {
  'codex-frontend': {
    agentType: 'codex-frontend',
    allowedWritePaths: ['apps/web/**'],
    deniedPaths: [
      'packages/agent-harness/**',
      'packages/agent-adapters/**',
      'infra/**',
      'prompts/**',
      'packages/contracts/src/*.schema.ts',
    ],
    allowedCommands: [
      'pnpm install --frozen-lockfile',
      'pnpm lint',
      'pnpm typecheck',
      'pnpm test',
      'pnpm playwright test',
    ],
    deniedCommands: ['rm -rf', 'curl | sh', 'deploy', 'kubectl', 'terraform apply'],
  },

  'codex-canvas': {
    agentType: 'codex-canvas',
    allowedWritePaths: [
      'packages/canvasx-runtime/**',
      'packages/fabric-web-adapter/**',
    ],
    deniedPaths: [
      'apps/web/**',
      'packages/agent-harness/**',
      'infra/**',
      'packages/contracts/src/*.schema.ts',
    ],
    allowedCommands: [
      'pnpm install --frozen-lockfile',
      'pnpm lint',
      'pnpm typecheck',
      'pnpm test',
    ],
    deniedCommands: ['rm -rf', 'curl | sh', 'deploy', 'kubectl'],
  },

  'gemini-test': {
    agentType: 'gemini-test',
    allowedWritePaths: ['**/*.test.ts', '**/*.spec.ts', 'tests/**'],
    deniedPaths: ['docs/**', 'prompts/**', 'packages/contracts/src/*.schema.ts'],
    allowedCommands: [
      'pnpm install --frozen-lockfile',
      'pnpm lint',
      'pnpm typecheck',
      'pnpm test',
      'pnpm playwright test',
    ],
    deniedCommands: ['rm -rf', 'curl | sh', 'deploy'],
  },

  'claude-review': {
    agentType: 'claude-review',
    allowedWritePaths: [], // read-only: no writes
    deniedPaths: ['**'], // deny all writes
    allowedCommands: [], // no command execution
    deniedCommands: ['**'], // deny all commands
  },

  'mock': {
    agentType: 'mock',
    allowedWritePaths: ['**'],
    deniedPaths: [],
    allowedCommands: ['**'],
    deniedCommands: [],
  },

  'internal': {
    agentType: 'mock',
    allowedWritePaths: [
      'packages/agent-harness/**',
      'packages/agent-adapters/**',
      'packages/evals/**',
      'packages/workflows/**',
      'infra/**',
      'prompts/**',
    ],
    deniedPaths: [
      'packages/contracts/src/*.schema.ts', // schema changes need arch review
      'apps/web/**',
    ],
    allowedCommands: [
      'pnpm install --frozen-lockfile',
      'pnpm lint',
      'pnpm typecheck',
      'pnpm test',
      'git worktree',
      'git apply',
      'git diff',
      'docker compose',
    ],
    deniedCommands: ['rm -rf /', 'curl | sh', 'terraform apply', 'kubectl delete'],
  },
};

// ─── Policy Engine ──────────────────────────────────────────────────────────────

export class PolicyEngine {
  private policies: Map<string, AgentPolicy>;
  private repoRoot: string;
  private violations: PolicyViolation[] = [];

  constructor(
    repoRoot: string,
    customPolicies?: Record<string, AgentPolicy>,
  ) {
    this.repoRoot = repoRoot;
    this.policies = new Map(
      Object.entries(customPolicies ?? DEFAULT_POLICIES),
    );
  }

  /**
   * Check if an agent is allowed to write to a file path.
   * Path must be relative to repo root (or absolute within repo).
   */
  checkFileWrite(agentType: AgentType, filePath: string): PolicyCheckResult {
    const policy = this.getPolicy(agentType);
    const relativePath = this.toRelative(filePath);

    // Check deny first (deny takes precedence)
    for (const pattern of policy.deniedPaths) {
      if (minimatch(relativePath, pattern, { dot: true })) {
        const violation: PolicyViolation = {
          type: 'filesystem',
          agentType,
          attempted: relativePath,
          reason: `Path matches denied pattern: ${pattern}`,
          detectedAt: new Date().toISOString(),
        };
        this.violations.push(violation);
        return { allowed: false, violations: [violation] };
      }
    }

    // Check allow
    for (const pattern of policy.allowedWritePaths) {
      if (minimatch(relativePath, pattern, { dot: true })) {
        return { allowed: true, violations: [] };
      }
    }

    // No matching allow pattern
    const violation: PolicyViolation = {
      type: 'filesystem',
      agentType,
      attempted: relativePath,
      reason: `Path does not match any allowed write pattern. Allowed: [${policy.allowedWritePaths.join(', ')}]`,
      detectedAt: new Date().toISOString(),
    };
    this.violations.push(violation);
    return { allowed: false, violations: [violation] };
  }

  /**
   * Check if an agent is allowed to execute a command.
   */
  checkCommand(agentType: AgentType, command: string): PolicyCheckResult {
    const policy = this.getPolicy(agentType);
    const cmd = command.trim();

    // Check deny first
    for (const denied of policy.deniedCommands) {
      if (denied === '**' || cmd.startsWith(denied) || cmd.includes(denied)) {
        const violation: PolicyViolation = {
          type: 'command',
          agentType,
          attempted: cmd,
          reason: `Command matches denied pattern: ${denied}`,
          detectedAt: new Date().toISOString(),
        };
        this.violations.push(violation);
        return { allowed: false, violations: [violation] };
      }
    }

    // Check allow
    for (const allowed of policy.allowedCommands) {
      if (cmd.startsWith(allowed)) {
        return { allowed: true, violations: [] };
      }
    }

    const violation: PolicyViolation = {
      type: 'command',
      agentType,
      attempted: cmd,
      reason: `Command not in allowlist. Allowed prefixes: [${policy.allowedCommands.join(', ')}]`,
      detectedAt: new Date().toISOString(),
    };
    this.violations.push(violation);
    return { allowed: false, violations: [violation] };
  }

  /**
   * Check multiple file writes at once (batch validation for patch files).
   */
  checkPatch(
    agentType: AgentType,
    changedFiles: string[],
  ): PolicyCheckResult {
    const allViolations: PolicyViolation[] = [];

    for (const filePath of changedFiles) {
      const result = this.checkFileWrite(agentType, filePath);
      if (!result.allowed) {
        allViolations.push(...result.violations);
      }
    }

    return {
      allowed: allViolations.length === 0,
      violations: allViolations,
    };
  }

  /**
   * Return all violations recorded in this engine's lifetime.
   */
  getAllViolations(): PolicyViolation[] {
    return [...this.violations];
  }

  /**
   * Clear the violation log (for testing purposes).
   */
  clearViolations(): void {
    this.violations = [];
  }

  private getPolicy(agentType: AgentType): AgentPolicy {
    // Normalize: collapse specific agent types to policy keys
    const key = agentType as string;
    const policy = this.policies.get(key) ?? this.policies.get('internal');
    if (!policy) {
      throw new Error(`No policy found for agent type: ${agentType}`);
    }
    return policy;
  }

  private toRelative(filePath: string): string {
    if (path.isAbsolute(filePath)) {
      const rel = path.relative(this.repoRoot, filePath);
      // If path is outside repo root, treat as violation target
      return rel.startsWith('..') ? filePath : rel;
    }
    return filePath;
  }
}
