# BoardX Agent Harness Demo — Outcome Card

**文档类型**: Outcome Card（成果卡）
**依赖**: [01-intent-brief.md](./01-intent-brief.md) 已确认
**状态**: Draft
**版本**: v1

---

## 1. 核心交付物

### 交付物 1：BoardX Agent Harness Dashboard
一个可运行的 Next.js web app，展示完整的 agentic 工程流程。

**可观察的能力：**
- 输入自然语言需求 → 生成结构化 RequirementPackage（含 hash）
- 实时展示 13 步工作流的执行状态
- 每个 agent 的进度、输出 artifact、边界违反报告
- 4 个人工审批 Modal（需要人类点击 Approve/Reject）
- 完整 trace log（每个 artifact 的来源、hash、审批记录）

### 交付物 2：Design Sprint Workshop Agent（生成的 mini-app）
Harness 流程完成后产出的可运行小程序。

**可观察的能力：**
- 用户输入 workshop goal → 生成 Design Sprint 框架
- Canvas 上出现 5+ frames（Understand/Define/Ideate/Prototype/Test）
- Canvas 上出现 20+ sticky notes（分布在各 frame 内）
- 展示 agent task graph（React Flow 可视化）

### 交付物 3：Release Package
证明交付完整性的可验证包。

**必须包含：**
- `release_package.json`（含 requirement_hash + output_artifact_hash）
- `test_report.json`（lint ✓ / typecheck ✓ / unit ✓ / e2e ✓）
- `trace_log.json`（完整 agent 执行轨迹）
- `human_approval_log.json`（4 个 gate 的审批记录）

---

## 2. 可测量的成功指标

### 自动化指标（由 Harness 验证）

| 指标 | 目标值 | 测量方式 |
|------|--------|----------|
| pnpm typecheck | pass | CI gate |
| pnpm lint | pass | CI gate |
| pnpm test | pass | CI gate |
| pnpm playwright test | pass | E2E gate |
| Canvas frame 数量 | ≥ 5 | acceptance eval |
| Canvas sticky 数量 | ≥ 20 | acceptance eval |
| Graph node 数量 | ≥ 5 | acceptance eval |
| Release package hash | 存在且有效 | artifact store |
| Human approval 记录 | ≥ 4 条 | approval log |
| Trace 覆盖 agent 数 | ≥ 6 个 agent | trace log |

### 演示指标（由 Product Owner 主观验收）

| 指标 | 验收标准 |
|------|----------|
| 流程可理解性 | 非技术观众在 5 分钟内理解整体流程 |
| Agent 边界可见性 | 能清楚说出每个 agent 做了什么、不能做什么 |
| 人类参与合理性 | 4 个 gate 的时机和内容合理，不多也不少 |
| 结果可重复性 | Replay Mode 演示：相同 hash 输出 |
| 整体演示时长 | 8-12 分钟，不超过 15 分钟 |

---

## 3. 排除在外的成果

**v1 不包括，不验证：**
- 多用户实时协作（Yjs / WebSocket）
- 生产级别的安全性（auth / billing / rate limiting）
- 多个 BoardX mini-app 的批量生成
- Agent 自主决定工作流（流程是固定 DAG）
- 与 Boardx-next monorepo 的代码共享

---

## 4. 风险与前提条件

| 风险 | 缓解措施 |
|------|----------|
| Gemini CLI API 不稳定 | Replay Mode 作为 fallback（mock adapter） |
| demo 环境配置失败 | docker-compose 一键启动，含健康检查 |
| LLM 生成内容不满足 acceptance criteria | Repair Loop（最多 5 次迭代） |
| 演示时 gate 无人操作 | 预设"auto-approve"模式用于 demo |

---

## 5. 下一步

Outcome Card 确认后，进入：

→ [03-agentic-architecture.md](./03-agentic-architecture.md)（定义 agentic 架构）
