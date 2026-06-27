/**
 * Worktree Manager — git worktree isolation for parallel agent execution
 *
 * ARCHITECTURE PRINCIPLE (docs/03-agentic-architecture.md §3):
 *   - Each agent runs in an isolated git worktree (not the main working tree)
 *   - Agents cannot see each other's in-progress changes
 *   - All changes are captured as patch files (git diff)
 *   - Patches are stored as artifacts and applied by the integration-agent
 *
 * Step 7 (Parallel Execution) creates 3 worktrees simultaneously:
 *   - codex-frontend-agent worktree
 *   - codex-canvas-agent worktree
 *   - gemini-test-agent worktree
 *
 * Each worktree is cleaned up after the patch is captured.
 *
 * Resolves: F-2005
 */

import { exec } from 'node:child_process';
import fs from 'node:fs/promises';
import path from 'node:path';
import { promisify } from 'node:util';

const execAsync = promisify(exec);

export interface WorktreeConfig {
  /** Absolute path to the git repo root */
  repoRoot: string;
  /** Directory to create worktrees in (default: <repoRoot>/.worktrees) */
  worktreeBaseDir?: string;
}

export interface WorktreeHandle {
  /** Unique ID for this worktree */
  id: string;
  /** Absolute path to the worktree directory */
  path: string;
  /** Branch name created for this worktree */
  branch: string;
  /** ISO datetime when this worktree was created */
  createdAt: string;
}

export interface PatchResult {
  /** Unified diff output (empty string if no changes) */
  diff: string;
  /** Files changed in this worktree */
  changedFiles: string[];
  /** Whether the diff is non-empty */
  hasChanges: boolean;
}

export class WorktreeManager {
  private repoRoot: string;
  private worktreeBaseDir: string;
  private activeWorktrees: Map<string, WorktreeHandle> = new Map();

  constructor(config: WorktreeConfig) {
    this.repoRoot = config.repoRoot;
    this.worktreeBaseDir = config.worktreeBaseDir ?? path.join(config.repoRoot, '.worktrees');
  }

  /**
   * Create a new isolated git worktree for an agent.
   * The worktree starts from the current HEAD of the main branch.
   */
  async create(agentId: string, runId: string): Promise<WorktreeHandle> {
    await fs.mkdir(this.worktreeBaseDir, { recursive: true });

    const worktreeId = `${runId}-${agentId}`;
    const branch = `harness/${runId}/${agentId}`;
    const worktreePath = path.join(this.worktreeBaseDir, worktreeId);

    // Create a new branch and worktree from current HEAD
    await this.git(`worktree add -b "${branch}" "${worktreePath}"`);

    const handle: WorktreeHandle = {
      id: worktreeId,
      path: worktreePath,
      branch,
      createdAt: new Date().toISOString(),
    };

    this.activeWorktrees.set(worktreeId, handle);
    return handle;
  }

  /**
   * Capture the diff of all changes made in the worktree.
   * Returns the unified patch (diff format) and list of changed files.
   */
  async capturePatch(worktreeId: string): Promise<PatchResult> {
    const handle = this.activeWorktrees.get(worktreeId);
    if (!handle) {
      throw new Error(`Worktree not found: ${worktreeId}`);
    }

    // Get staged + unstaged changes relative to the base branch
    const { stdout: diff } = await this.gitIn(
      handle.path,
      `diff HEAD --unified=3`,
    );

    // Get list of changed files
    const { stdout: fileList } = await this.gitIn(
      handle.path,
      `diff HEAD --name-only`,
    );

    const changedFiles = fileList
      .trim()
      .split('\n')
      .filter((f) => f.length > 0);

    return {
      diff: diff.trim(),
      changedFiles,
      hasChanges: diff.trim().length > 0,
    };
  }

  /**
   * Apply a patch to the main working tree.
   * Used by the integration-agent to merge approved patches.
   */
  async applyPatch(patchContent: string, targetDir?: string): Promise<void> {
    const target = targetDir ?? this.repoRoot;
    const patchFile = path.join(this.worktreeBaseDir, `temp-patch-${Date.now()}.diff`);

    try {
      await fs.writeFile(patchFile, patchContent, 'utf8');
      await this.gitIn(target, `apply --check "${patchFile}"`);
      await this.gitIn(target, `apply "${patchFile}"`);
    } finally {
      await fs.unlink(patchFile).catch(() => {/* best effort */});
    }
  }

  /**
   * Remove a worktree and delete its branch.
   * Called after the patch has been captured and stored as an artifact.
   */
  async remove(worktreeId: string): Promise<void> {
    const handle = this.activeWorktrees.get(worktreeId);
    if (!handle) return;

    try {
      await this.git(`worktree remove "${handle.path}" --force`);
      await this.git(`branch -D "${handle.branch}"`);
    } catch (e) {
      // Best effort — log but don't throw
      console.warn(`[worktree-manager] Failed to clean up ${worktreeId}:`, e);
    }

    this.activeWorktrees.delete(worktreeId);
  }

  /**
   * Remove all active worktrees. Used on harness shutdown / error.
   */
  async removeAll(): Promise<void> {
    const ids = Array.from(this.activeWorktrees.keys());
    await Promise.all(ids.map((id) => this.remove(id)));
  }

  /**
   * List all active worktrees.
   */
  listActive(): WorktreeHandle[] {
    return Array.from(this.activeWorktrees.values());
  }

  private async git(args: string): Promise<{ stdout: string; stderr: string }> {
    return execAsync(`git ${args}`, { cwd: this.repoRoot });
  }

  private async gitIn(
    cwd: string,
    args: string,
  ): Promise<{ stdout: string; stderr: string }> {
    return execAsync(`git ${args}`, { cwd });
  }
}
