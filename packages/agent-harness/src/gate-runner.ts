/**
 * Gate Runner — 人工审批门控
 *
 * ARCHITECTURE PRINCIPLE (docs/03-agentic-architecture.md §5):
 *   4 个人工审批节点：
 *   1. product-owner-approval   — Step 1 后（RequirementPackage 确认）
 *   2. architect-approval       — Step 3 后（架构确认）
 *   3. review-approval          — Step 8 后（patch review）
 *   4. final-release-approval   — Step 12 后（最终发布）
 *
 * Gate 生命周期：
 *   pending → open（等待人类响应）→ approved | rejected
 *
 * 实现方式（v1 Demo）：
 *   - 通过 SSE 推送给 Dashboard
 *   - Dashboard 显示 ApprovalModal
 *   - 人类点击 Approve/Reject → POST /api/gate/:id/decision
 *   - Gate 通过 polling 检查决定
 *
 * Resolves: F-2004
 */

export type GateStatus = 'pending' | 'open' | 'approved' | 'rejected' | 'auto-approved';

export type GateId =
  | 'product-owner-approval'
  | 'architect-approval'
  | 'review-approval'
  | 'final-release-approval';

export interface Gate {
  id: string;
  gateId: GateId;
  runId: string;
  /** Human-readable description shown in the ApprovalModal */
  description: string;
  /** Artifacts that the reviewer should examine before deciding */
  artifactIds: string[];
  status: GateStatus;
  openedAt?: string;
  closedAt?: string;
  decision?: 'approved' | 'rejected';
  decidedBy?: string;
  rejectionReason?: string;
}

export interface GateDecision {
  decision: 'approved' | 'rejected';
  decidedBy: string;
  rejectionReason?: string;
}

export interface GateRunnerConfig {
  /** Max time to wait for human decision (ms). Default: 30 minutes. */
  timeoutMs?: number;
  /** Poll interval for checking decision (ms). Default: 1 second. */
  pollIntervalMs?: number;
  /**
   * Auto-approve mode: skip human input, approve automatically.
   * USE ONLY in demo/replay mode — never in production.
   */
  autoApprove?: boolean;
  /** Auto-approve delay (ms) to simulate human thinking. Default: 0 */
  autoApproveDelayMs?: number;
}

export class GateRunner {
  private gates: Map<string, Gate> = new Map();
  private decisions: Map<string, GateDecision> = new Map();
  private config: Required<GateRunnerConfig>;

  constructor(config: GateRunnerConfig = {}) {
    this.config = {
      timeoutMs: config.timeoutMs ?? 30 * 60 * 1000,
      pollIntervalMs: config.pollIntervalMs ?? 1000,
      autoApprove: config.autoApprove ?? false,
      autoApproveDelayMs: config.autoApproveDelayMs ?? 0,
    };
  }

  /**
   * Open a gate and wait for human decision.
   * Resolves with the decision, or rejects on timeout.
   */
  async openAndWait(
    runId: string,
    gateId: GateId,
    description: string,
    artifactIds: string[],
  ): Promise<GateDecision> {
    const instanceId = `${runId}-${gateId}`;

    const gate: Gate = {
      id: instanceId,
      gateId,
      runId,
      description,
      artifactIds,
      status: 'open',
      openedAt: new Date().toISOString(),
    };

    this.gates.set(instanceId, gate);

    if (this.config.autoApprove) {
      // Demo / Replay Mode: auto-approve after delay
      if (this.config.autoApproveDelayMs > 0) {
        await sleep(this.config.autoApproveDelayMs);
      }
      const decision: GateDecision = {
        decision: 'approved',
        decidedBy: 'auto-approve (demo mode)',
      };
      this.closeGate(instanceId, decision);
      return decision;
    }

    // Wait for human decision
    return this.pollForDecision(instanceId);
  }

  /**
   * Submit a decision for an open gate.
   * Called by the Dashboard API endpoint: POST /api/gate/:gateId/decision
   */
  submitDecision(gateInstanceId: string, decision: GateDecision): void {
    const gate = this.gates.get(gateInstanceId);
    if (!gate) {
      throw new Error(`Gate not found: ${gateInstanceId}`);
    }
    if (gate.status !== 'open') {
      throw new Error(`Gate ${gateInstanceId} is not open (status: ${gate.status})`);
    }
    this.decisions.set(gateInstanceId, decision);
  }

  /**
   * Get gate by instance ID.
   */
  getGate(gateInstanceId: string): Gate | undefined {
    return this.gates.get(gateInstanceId);
  }

  /**
   * Get all gates for a run.
   */
  getRunGates(runId: string): Gate[] {
    return Array.from(this.gates.values()).filter((g) => g.runId === runId);
  }

  /**
   * Get all approval records for a run (for ReleasePackage).
   */
  getApprovalLog(runId: string): Array<{
    gateId: GateId;
    decision: 'approved' | 'rejected';
    decidedBy: string;
    timestamp: string;
    rejectionReason?: string;
  }> {
    return this.getRunGates(runId)
      .filter((g) => g.status === 'approved' || g.status === 'rejected' || g.status === 'auto-approved')
      .map((g) => ({
        gateId: g.gateId,
        decision: g.decision ?? 'approved',
        decidedBy: g.decidedBy ?? 'unknown',
        timestamp: g.closedAt ?? new Date().toISOString(),
        ...(g.rejectionReason !== undefined ? { rejectionReason: g.rejectionReason } : {}),
      }));
  }

  private closeGate(instanceId: string, decision: GateDecision): void {
    const gate = this.gates.get(instanceId);
    if (!gate) return;

    gate.status = decision.decision === 'approved'
      ? (this.config.autoApprove ? 'auto-approved' : 'approved')
      : 'rejected';
    gate.decision = decision.decision;
    gate.decidedBy = decision.decidedBy;
    gate.closedAt = new Date().toISOString();
    if (decision.rejectionReason !== undefined) {
      gate.rejectionReason = decision.rejectionReason;
    }
    this.gates.set(instanceId, gate);
  }

  private async pollForDecision(instanceId: string): Promise<GateDecision> {
    const deadline = Date.now() + this.config.timeoutMs;

    while (Date.now() < deadline) {
      const decision = this.decisions.get(instanceId);
      if (decision !== undefined) {
        this.closeGate(instanceId, decision);
        this.decisions.delete(instanceId);
        return decision;
      }
      await sleep(this.config.pollIntervalMs);
    }

    // Timeout: close gate as rejected
    const timeoutDecision: GateDecision = {
      decision: 'rejected',
      decidedBy: 'system',
      rejectionReason: `Gate timed out after ${this.config.timeoutMs}ms`,
    };
    this.closeGate(instanceId, timeoutDecision);
    throw new Error(`Gate ${instanceId} timed out`);
  }
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}
