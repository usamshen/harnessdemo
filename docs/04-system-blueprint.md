# BoardX Agent Harness Demo — System Blueprint

**文档类型**: System Blueprint（系统蓝图）
**依赖**: [03-agentic-architecture.md](./03-agentic-architecture.md) 已确认
**状态**: Draft → 需 System Architect 确认

---

## 1. 模块结构

```
harnessdemo/                              ← 独立 monorepo（不依赖 Boardx-next）
│
├── apps/
│   └── web/                             ← Harness Dashboard（Next.js 15）
│       ├── app/
│       │   ├── page.tsx                 ← Dashboard 主页
│       │   ├── preview/[runId]/         ← Workshop Preview
│       │   └── api/
│       │       ├── harness/             ← POST /run, GET /:id/status (SSE)
│       │       ├── gate/                ← POST /:gateId/approve|reject
│       │       ├── artifacts/           ← GET /:artifactId
│       │       └── workshop/            ← POST /generate
│       └── components/
│           ├── RequirementCard.tsx
│           ├── AgentWorkflowGraph.tsx   ← React Flow
│           ├── AgentLanes.tsx
│           ├── ArtifactCanvas.tsx
│           ├── ApprovalModal.tsx
│           └── TraceViewer.tsx
│
├── packages/
│   ├── contracts/                       ← @harness/contracts（Zod schemas）
│   │   └── src/
│   │       ├── requirement.schema.ts    ✅ 已完成
│   │       ├── release.schema.ts        ✅ 已完成
│   │       ├── agent-run.schema.ts      ✅ 已完成
│   │       ├── artifact.schema.ts       ✅ 已完成
│   │       ├── canvas-command.schema.ts ✅ 已完成
│   │       ├── graph.schema.ts          ✅ 已完成
│   │       └── index.ts                 ✅ 已完成
│   │
│   ├── agent-harness/                   ← @harness/agent-harness（控制面）
│   │   └── src/
│   │       ├── orchestrator.ts          ← runHarness() 主循环
│   │       ├── policy-engine.ts         ← 硬边界执行
│   │       ├── artifact-store.ts        ← 内容寻址存储
│   │       ├── gate-runner.ts           ← 人工审批门控
│   │       ├── worktree-manager.ts      ← git worktree 隔离
│   │       └── model-router.ts          ← LLM 路由（LiteLLM-compatible）
│   │
│   ├── agent-adapters/                  ← @harness/agent-adapters（执行适配器）
│   │   └── src/
│   │       ├── types.ts                 ← AgentAdapter interface
│   │       ├── gemini-adapter.ts        ← Gemini CLI（v1 真实接入）
│   │       ├── claude-code-adapter.ts   ← Claude Code（v1 stub）
│   │       ├── codex-adapter.ts         ← Codex CLI（v1 stub）
│   │       └── mock-adapter.ts          ← Replay mode（100% 确定性）
│   │
│   ├── canvasx-runtime/                 ← @harness/canvasx-runtime（命令执行）
│   │   └── src/
│   │       ├── types.ts                 ← CanvasCommand + CanvasState
│   │       ├── executor.ts              ← 命令 → 状态变更
│   │       └── validator.ts             ← schema + 语义验证
│   │
│   ├── fabric-web-adapter/              ← @harness/fabric-web-adapter（渲染器）
│   │   └── src/
│   │       └── render-command.ts        ← CanvasCommand → Fabric.js 对象
│   │
│   ├── graph-runtime/                   ← @harness/graph-runtime（图运行时）
│   │   └── src/
│   │       ├── graph.ts                 ← GraphNode + GraphEdge 类型
│   │       └── planner.ts               ← 生成 Design Sprint task graph
│   │
│   ├── reactflow-web-adapter/           ← @harness/reactflow-web-adapter（图渲染）
│   │   └── src/
│   │       └── graph-to-reactflow.ts    ← Graph → React Flow nodes/edges
│   │
│   ├── evals/                           ← @harness/evals（验证层）
│   │   └── src/
│   │       └── acceptance-eval.ts       ← SuccessCriterion 评估
│   │
│   └── workflows/                       ← @harness/workflows（Temporal）
│       └── temporal/
│           └── src/
│               ├── requirement-to-release.workflow.ts
│               └── activities.ts
│
├── prompts/                             ← Agent 系统提示词（每个 agent 一个文件）
│   ├── product-spec-agent.md
│   ├── architect-agent.md
│   ├── canvas-agent.md
│   ├── test-agent.md
│   └── review-agent.md
│
├── demo/                                ← Demo 固定资产
│   ├── requirement-package.yaml         ← 标准化输入合约（Design Sprint Workshop Agent）
│   ├── fixtures/                        ← Replay Mode 用的预生成 artifacts
│   │   ├── product-spec-agent/
│   │   ├── architect-agent/
│   │   ├── codex-frontend-agent/
│   │   ├── gemini-test-agent/
│   │   └── claude-review-agent/
│   └── demo-script.md                   ← 现场演示脚本（20 步）
│
├── infra/                               ← 基础设施配置
│   ├── docker-compose.yml               ← postgres + minio + temporal + temporal-ui
│   └── postgres/
│       └── init.sql                     ← AGE + pgvector 初始化
│
├── docs/                                ← 项目文档（在 issues 之前完成）
│   ├── 01-intent-brief.md               ✅ 已完成
│   ├── 02-outcome-card.md               ✅ 已完成
│   ├── 03-agentic-architecture.md       ✅ 已完成
│   ├── 04-system-blueprint.md           ← 本文档
│   └── 05-project-management-process.md ✅ 已完成
│
├── .agents/
│   └── AGENTS.md                        ← 所有 AI agent 必须阅读的规则
│
└── scripts/
    ├── validate-requirement.ts           ← 验证 requirement-package.yaml
    └── generate-issues.ts               ← 从 task graph 生成 GitHub issues

```

---

## 2. 模块依赖关系

```
contracts  ←─── 所有其他模块都依赖
    │
    ├── agent-harness  ←── 控制所有执行流程
    │       ↑
    │   agent-adapters（harness 调用 adapters）
    │
    ├── canvasx-runtime ←── fabric-web-adapter（纯渲染，不回调）
    │
    ├── graph-runtime ←── reactflow-web-adapter（纯渲染，不回调）
    │
    ├── evals ←── 被 agent-harness 调用
    │
    └── workflows ←── 包装 agent-harness，被 apps/web API 调用
```

**关键约束：**
- `contracts` 包不能依赖任何其他 harness 包
- `fabric-web-adapter` 不能导出 Fabric.js 类型到 `contracts` 或 `canvasx-runtime`
- `reactflow-web-adapter` 不能导出 React Flow 类型到 `contracts` 或 `graph-runtime`
- `agent-harness` 是唯一能同时访问多个 agent-adapters 的模块

---

## 3. 数据流定义

### 3.1 Harness 主数据流

```
[User Input]
    │ raw_request (string)
    ▼
[requirement-normalizer]
    │ RequirementPackage (YAML, validated by Zod)
    │ ─── stored in: ArtifactStore + PostgreSQL ───
    ▼
[product-spec-agent]
    │ PRD.md + acceptance.md
    │ ─── stored in: MinIO ───
    ▼
[architect-agent]
    │ architecture.md + ADR-*.md
    ▼
[task-planner-agent]
    │ task_graph.json (validates against GraphSchema)
    ▼
[context-builder-agent]
    │ context_bundle_*.json (one per parallel agent)
    ▼
[agent-run-planner]
    │ agent_run_plan.json (array of AgentRun, validates against AgentRunSchema)
    ▼
[PARALLEL EXECUTION via git worktrees]
    ├── codex-frontend-agent → patch.diff → ArtifactStore
    ├── codex-canvas-agent   → patch.diff → ArtifactStore
    └── gemini-test-agent    → tests.patch → ArtifactStore
    ▼
[claude-review-agent]  (read-only)
    │ review.md + fix_tasks.json
    ▼
[integration-agent]
    │ integrated branch
    ▼
[qa-eval-agent]
    │ test_report.json + eval_report.json (validates against EvalResultSchema)
    ▼
[release-agent]
    │ release_package.json (validates against ReleasePackageSchema)
    ▼
[trace-persister]
    │ trace_log.json (immutable, content-addressed)
```

### 3.2 CanvasX 数据流

```
[Workshop Agent output]
    │ CanvasCommandBatch (validates against CanvasCommandBatchSchema)
    ▼
[canvasx-runtime/validator.ts]  ← schema validation + semantic check
    │ ValidationResult
    ▼ (if valid)
[canvasx-runtime/executor.ts]
    │ CanvasState (renderer-neutral)
    ▼
[fabric-web-adapter/render-command.ts]  ← Fabric.js (browser only)
    │ Fabric.js canvas objects
    ▼
[Browser Canvas]
```

### 3.3 Graph 数据流

```
[task_graph.json]  ← source of truth
    ▼
[graph-runtime/graph.ts]  ← pure TypeScript types
    ▼
[reactflow-web-adapter/graph-to-reactflow.ts]  ← rendering only
    ▼
[React Flow component]  ← display only
```

---

## 4. 持久化策略

| 数据类型 | 存储位置 | 格式 | 保留策略 |
|---------|---------|------|---------|
| RequirementPackage | PostgreSQL + MinIO | YAML/JSON | 永久 |
| Artifacts (spec, patch, review) | MinIO | 各格式 | 永久 |
| Artifact metadata | PostgreSQL | JSONB | 永久 |
| Workflow state | Temporal | 内部格式 | 30天 |
| Human approvals | PostgreSQL | JSONB | 永久 |
| Release packages | PostgreSQL + MinIO | JSON | 永久 |
| Trace logs | MinIO | JSONL | 永久 |
| Canvas state | Memory (demo) | CanvasState | Session |

---

## 5. API 边界

### Harness API（apps/web/app/api/）

| Method | Path | 输入 | 输出 | 副作用 |
|--------|------|------|------|--------|
| POST | /api/harness/run | HarnessInput | { runId: string } | 启动 Temporal workflow |
| GET | /api/harness/:runId/status | — | SSE stream of WorkflowEvent | 实时状态推送 |
| GET | /api/harness/:runId/result | — | ReleasePackage | — |
| POST | /api/harness/gate/:gateId/approve | GateDecision | { ok: true } | 发送 Temporal signal |
| POST | /api/harness/gate/:gateId/reject | GateDecision | { ok: true } | 发送 Temporal signal |
| GET | /api/artifacts/:artifactId | — | Artifact + content | — |
| POST | /api/workshop/generate | { goal: string } | { runId: string } | 启动 workshop 专用 run |

---

## 6. 下一步

→ 创建 `demo/requirement-package.yaml`（demo 的标准化输入）  
→ 创建 `.agents/AGENTS.md`（agent 规则）  
→ 创建 Agent Task Graph → 转成 GitHub Issues
