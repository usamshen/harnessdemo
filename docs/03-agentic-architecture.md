# BoardX Agent Harness Demo — Agentic Architecture

**文档类型**: Agentic Architecture（智能体架构）
**依赖**: [02-outcome-card.md](./02-outcome-card.md) 已确认
**状态**: Draft → 需 System Architect 确认
**版本**: v1

---

## 1. 核心架构原则

### 原则 1：黑盒定义（Black Box Contract）

整个系统是一个函数：

```
ReleasePackage = BoardXHarness.run(
  RequirementPackage,   // 输入：结构化需求合约
  ContextSnapshot,      // 输入：repo 快照 / git ref
  ToolchainLock,        // 输入：工具链版本锁定
  ExecutionPolicy       // 输入：策略（最大迭代、审批规则）
)
```

**输入必须严格定义，输出必须严格验证。** 不允许"大概是这样"。

### 原则 2：Contract-First（合约优先）

```
自然语言需求  →  [Requirement Normalizer]  →  RequirementPackage.yaml
                                                     ↓
                                          (机器可读，含 hash，可版本化)
```

没有通过 schema 验证的 RequirementPackage，任何 agent 不能开始工作。

### 原则 3：Agent 不直接协作，Artifact 协作

```
Agent A  →  [Artifact Store]  →  Agent B
                  ↑
            Harness 是唯一的调度者
```

Agent 之间没有直接通信。所有信息交换通过 Artifact Store 中的 content-addressed artifact 完成。

### 原则 4：Prompt 是软边界，Policy Engine 是硬边界

```
Agent 被告知（软）：你只能修改 apps/web/**
Agent 被强制（硬）：Policy Engine 检查每次文件写入，违规 → 立即终止
```

不依赖 agent "听话"，依赖系统强制约束。

### 原则 5：Gate 是确定性的，Agent 可以是概率性的

```
Agent（概率性）→ 生成代码
Gate（确定性）→ pnpm test 全通过 OR 拒绝 → 不允许"基本上对"进入 release
```

---

## 2. 7 层系统架构

```
┌────────────────────────────────────────────────────────────┐
│  Layer 1: BoardX Harness UI                                 │
│  Next.js + shadcn/ui + Tailwind + React Flow               │
│  Requirement Card | Workflow Graph | Agent Lanes            │
│  Artifact Canvas | Approval Modal | Trace Viewer            │
└─────────────────────────┬──────────────────────────────────┘
                          │ HTTP / SSE
┌─────────────────────────▼──────────────────────────────────┐
│  Layer 2: Harness API                                       │
│  Next.js API Routes                                         │
│  POST /api/harness/run                                      │
│  GET  /api/harness/:runId/status  (SSE stream)              │
│  POST /api/harness/gate/:gateId/decision                    │
│  GET  /api/artifacts/:artifactId                            │
└─────────────────────────┬──────────────────────────────────┘
                          │ Temporal Client SDK
┌─────────────────────────▼──────────────────────────────────┐
│  Layer 3: Durable Workflow Layer                            │
│  Temporal workflow: requirement → release                   │
│  - crash recovery + checkpoint                              │
│  - gate: workflow.signal('approve' | 'reject')             │
│  - 13 activities, each with retry policy                    │
└─────────────────────────┬──────────────────────────────────┘
                          │
┌─────────────────────────▼──────────────────────────────────┐
│  Layer 4: Agent Orchestration Layer                         │
│  LangGraph subgraphs for complex single-agent flows         │
│  - HITL interrupt at gate nodes                             │
│  - State machine for repair loop                            │
│  - Streaming output to UI                                   │
└─────────────────────────┬──────────────────────────────────┘
                          │
┌─────────────────────────▼──────────────────────────────────┐
│  Layer 5: Agent Execution Layer                             │
│  Agent Adapters + Policy Engine + Worktree Manager          │
│  - gemini-adapter  (real: Gemini CLI)                       │
│  - claude-adapter  (stub → future)                          │
│  - codex-adapter   (stub → future)                          │
│  - mock-adapter    (replay mode)                            │
└─────────────────────────┬──────────────────────────────────┘
                          │
┌─────────────────────────▼──────────────────────────────────┐
│  Layer 6: Context + Knowledge Layer                         │
│  PostgreSQL + Apache AGE (graph) + pgvector (semantic)      │
│  MinIO / S3 (artifacts, specs, patches, reports)            │
└─────────────────────────┬──────────────────────────────────┘
                          │
┌─────────────────────────▼──────────────────────────────────┐
│  Layer 7: Verification + Release Layer                      │
│  lint / typecheck / unit / e2e / acceptance eval            │
│  Release package builder + trace persister                  │
└────────────────────────────────────────────────────────────┘
```

---

## 3. Agent 边界定义（完整版）

### 3.1 Agent 类型、职责、边界

| Agent | 职责 | 输入（从 Artifact Store 读） | 输出（写入 Artifact Store） | 文件边界（硬约束） | 禁止事项 |
|-------|------|------------------------------|-----------------------------|--------------------|----------|
| **requirement-normalizer** | 自然语言 → RequirementPackage | raw_request.txt | requirement_package.yaml | 无文件写入权限（只生成 artifact） | 不能写代码 |
| **product-spec-agent** | 写 PRD + acceptance criteria | requirement_package.yaml | PRD.md, acceptance.md | docs/spec/** | 不能改架构 |
| **architect-agent** | 设计模块边界 + ADR | PRD.md + target_stack | architecture.md, ADR-*.md | docs/architecture/** | 不能写业务代码 |
| **task-planner-agent** | 生成任务 DAG | PRD.md + architecture.md | task_graph.json | 无文件写入权限 | 不能执行任务 |
| **context-builder-agent** | 收集 repo context | task_graph.json + repo | context_bundle_*.json | 只读 | 不能改文件 |
| **codex-frontend-agent** | Next.js / shadcn UI | task spec + context | patch.diff | `apps/web/**` only | 不能改 AI routing |
| **codex-canvas-agent** | CanvasX runtime | task spec + context | patch.diff | `packages/canvasx-runtime/**`, `packages/fabric-web-adapter/**` | 不能改 harness |
| **gemini-test-agent** | 生成测试 + 执行 | code + acceptance.md | tests.patch, test_report.json | `**/*.test.ts`, `**/*.spec.ts`, `tests/**` | 不能改 product spec |
| **claude-review-agent** | Code review + refactor suggestion | patch.diff + spec | review.md, fix_tasks.json | **read-only**（不能写任何文件） | 不能直接 merge |
| **integration-agent** | 合并 patch | approved patches | integrated branch | 所有已批准的 patch 涉及路径 | 不能绕过 tests |
| **qa-eval-agent** | lint/typecheck/unit/e2e | integrated branch | eval_report.json | **read-only** | 不能修改代码 |
| **release-agent** | 打包 release | verified branch | release_package.json | **read-only** | 不能改变 verified code |

### 3.2 Agent 执行器映射（v1）

| Agent Role | v1 执行器 | v2+ |
|------------|-----------|-----|
| requirement-normalizer | internal (LLM API) | — |
| product-spec-agent | mock (fixture) | Gemini |
| architect-agent | mock (fixture) | Claude Code |
| task-planner-agent | internal | — |
| codex-frontend-agent | mock (fixture) | Codex CLI |
| codex-canvas-agent | mock (fixture) | Codex CLI |
| **gemini-test-agent** | **Gemini CLI（真实接入）** | — |
| claude-review-agent | mock (fixture) | Claude Code |
| integration-agent | internal | — |
| qa-eval-agent | internal (shell) | — |
| release-agent | internal | — |

---

## 4. 13 步固定工作流（不可修改顺序）

```
Step 0  Intake           raw request → schema validation
   ↓
Step 1  Normalize        → RequirementPackage.yaml  [GATE: Product Owner Approval]
   ↓
Step 2  Product Spec     → PRD.md + acceptance.md
   ↓
Step 3  Architecture     → architecture.md + ADRs   [GATE: Architect Approval]
   ↓
Step 4  Task Decompose   → task_graph.json
   ↓
Step 5  Context Build    → context_bundle_*.json
   ↓
Step 6  Agent Assign     → agent_run_plan.json
   ↓
Step 7  ║ Parallel ║     → patches (codex-frontend ║ codex-canvas ║ gemini-test)
   ↓
Step 8  Review           → review.md + fix_tasks    [GATE: Reviewer Approval]
   ↓
Step 9  Integration      → integrated branch
   ↓
Step 10 Verification     → test_report.json + eval_report.json
   ↓
Step 11 Repair Loop      (if failed: max 5 iterations back to Step 7)
   ↓
Step 12 Release Package  → release_package.json     [GATE: Final Approval]
   ↓
Step 13 Trace Persist    → trace_log.json (immutable)
```

**关键约束：**
- Step 7 是唯一允许并行的步骤
- Step 8 之后必须收敛（不能再并行）
- 任何 Gate 被 Reject → 工作流终止，产出 FailedReleasePackage
- Step 11 超过 5 次 → 工作流终止，产出 FailedReleasePackage

---

## 5. 4 个人类参与节点

| Gate | 时机 | 人类角色 | 审批内容 | Reject 后果 |
|------|------|----------|----------|------------|
| **product-owner-approval** | Step 1 后 | Product Owner | RequirementPackage 是否准确反映意图 | 工作流终止 |
| **architect-approval** | Step 3 后 | System Architect | 架构决策是否合理，依赖是否合适 | 工作流终止 |
| **review-approval** | Step 8 后 | Tech Reviewer | patch 是否安全，是否有重大问题 | 返回 Repair Loop |
| **final-release-approval** | Step 12 后 | Product Owner | 最终软件是否满足需求 | 工作流终止 |

---

## 6. Policy Engine 规则

```yaml
filesystem:
  default: deny
  allow_by_agent:
    codex-frontend-agent:    [apps/web/**, packages/contracts/**]
    codex-canvas-agent:      [packages/canvasx-runtime/**, packages/fabric-web-adapter/**]
    gemini-test-agent:       ["**/*.test.ts", "**/*.spec.ts", "tests/**"]
    claude-review-agent:     []  # read-only, no writes

commands:
  allow:
    - pnpm install --frozen-lockfile
    - pnpm lint
    - pnpm typecheck
    - pnpm test
    - pnpm playwright test
  deny:
    - "rm -rf"
    - "curl | sh"
    - deploy
    - kubectl
    - "terraform apply"

network:
  default: deny
  allow: [model_gateway, package_registry_readonly]

approval_required:
  - package_dependency_change
  - database_migration
  - infra_change
```

---

## 7. 两种运行模式

### Replay Mode（演示用，确定性 100%）
- 使用 mock adapter + fixture artifacts
- 相同输入 → 相同 artifact hash
- 适合现场演示，不依赖网络和 API

### Fresh Agent Mode（真实运行）
- 接入真实 Gemini CLI
- 不保证相同代码，但保证通过相同 acceptance gate
- 适合展示真实 agentic 能力

---

## 8. Artifact 流动图

```
RequirementPackage.yaml
        ↓
    PRD.md  ←────────────────────────────────┐
    acceptance.md                            │
        ↓                                    │
    architecture.md                          │
    ADR-*.md                                 │
        ↓                                    │
    task_graph.json                          │
        ↓                                    │
    context_bundle_*.json                    │
        ↓                           (review loop)
    agent_run_plan.json                      │
        ↓                                    │
    [PARALLEL]                               │
    patch.diff (frontend)  ─┐               │
    patch.diff (canvas)    ─┼── review.md ──┘
    tests.patch            ─┘
        ↓
    integrated branch
        ↓
    test_report.json
    eval_report.json
        ↓
    release_package.json
    trace_log.json
    human_approval_log.json
```

---

## 9. 架构决策记录（ADR）

### ADR-001: 使用 Temporal 作为 durable workflow runtime
**决策**: 使用 Temporal（而非自制状态机）
**原因**: crash recovery + checkpoint，演示流程不会因进程重启丢失状态
**替代方案**: 自制状态机（太复杂），GitHub Actions（不适合 agentic 流程）

### ADR-002: CanvasX commands 作为 canvas mutation 的唯一接口
**决策**: AI agent 只能通过 CanvasCommand batch 修改 canvas
**原因**: 所有 canvas 修改可被验证、审计、撤销
**替代方案**: 直接操作 Fabric.js API（无法验证、审计困难）

### ADR-003: React Flow 作为 graph 的 rendering adapter（非 source of truth）
**决策**: Graph 数据存储为 renderer-neutral JSON，React Flow 只是一种渲染器
**原因**: 避免被 React Flow 锁定；future-proof for server-side graph rendering
**替代方案**: 直接存 React Flow state（难以迁移，无法在 server-side 使用）

### ADR-004: 完全独立 repo，不复用 Boardx-next packages
**决策**: harnessdemo 是 standalone repo，不 link Boardx-next
**原因**: demo 必须能在任何机器上独立运行，不依赖 monorepo 环境
**替代方案**: pnpm workspace link（安装和配置复杂，demo 风险高）

---

## 10. 下一步

System Architect 确认此文档后，进入：

→ [04-system-blueprint.md](./04-system-blueprint.md)（模块边界 + 数据流）
→ [05-project-management-process.md](./05-project-management-process.md)（项目管理过程）
