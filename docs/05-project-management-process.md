# BoardX Agent Harness Demo — Project Management Process

**文档类型**: Project Management Process（项目管理过程）
**依赖**: [03-agentic-architecture.md](./03-agentic-architecture.md) 已确认
**状态**: Draft
**版本**: v1

---

## 1. 核心理念

> **AI agent 是受控的开发贡献者，不是自主的决策者。**

在这个项目中，人类定义"做什么"和"对不对"，AI agent 执行"怎么做"。

### 角色分工

| 角色 | 主要职责 | 不能委托给 AI 的决策 |
|------|----------|----------------------|
| **Product Owner** | 定义意图、确认需求、验收最终结果 | 产品方向判断 |
| **System Architect** | 设计边界、审批架构、控制技术风险 | 架构原则取舍 |
| **Tech Reviewer** | 高风险 patch review | 安全 / 权限相关判断 |
| **AI Coding Agent** (Codex/Gemini/Claude) | 实现具体任务、生成测试、代码审查 | 以上任何决策 |

---

## 2. 工作流程的正确顺序

### 阶段 0：项目文档（必须在任何 issue 之前完成）

```
[Product Owner] 写 Intent Brief
      ↓ 确认
[Product Owner + Architect] 写 Outcome Card
      ↓ 确认
[Architect] 写 Agentic Architecture
      ↓ 确认
[Architect] 写 System Blueprint
      ↓ 确认
[Architect] 写 RequirementPackage.yaml（标准化输入合约）
      ↓ 确认（Product Owner 审批）
[AI PM] 生成 Agent Task Graph（从文档中派生 → 转成 Issues）
      ↓
Issues 创建（有文档支撑的 issues）
```

### 阶段 1：Sprint 执行

每个 Sprint 按照以下步骤：

```
Step 1: Intent Clarification
  - 产出：Intent Brief（本项目已完成）

Step 2: Outcome Definition  
  - 产出：Outcome Card（本项目已完成）

Step 3: Architecture Sync
  - 产出：Agentic Architecture + System Blueprint（本项目已完成）

Step 4: Task Orchestration
  - 产出：Agent Task Graph → GitHub Issues
  - 规则：每个 issue 必须关联到 architecture 文档中的模块

Step 5: Context Preparation
  - 产出：每个 issue 的 Context Package（agent 读取的输入上下文）
  - 规则：没有 Context Package 的 issue 不能分配给 agent

Step 6: Agent Execution
  - agent 通过 issue number 认领任务
  - agent 在 PR 描述中引用 issue：Resolves #N
  - 每个 agent 只能修改 issue 中明确列出的文件

Step 7: Verification
  - pnpm typecheck / lint / test 全部通过
  - Acceptance criteria 全部满足

Step 8: Human Review
  - Code review（非自动）
  - Architecture review（如有边界变化）
  - Gate approval（4 个人工节点）

Step 9: Release
  - 合并 PR + 生成 Release Package
```

---

## 3. GitHub Issue 的正确使用方式

### Issue 必须包含的内容

每个 issue 在创建前，必须已存在：
1. **对应的架构文档段落**（指向 docs/ 中的具体章节）
2. **明确的文件边界**（agent 可以修改的文件列表）
3. **可测试的 Acceptance Criteria**（Given/When/Then 格式）
4. **Context Package**（agent 执行任务时需要读取的上下文）

### Issue Template（标准格式）

```markdown
## 背景
[引用架构文档：docs/XX.md#section]

## 任务描述
[清晰的一句话描述]

## Agent 分配
- 执行者: [codex / claude-code / gemini / internal]
- 关联架构: [docs/03-agentic-architecture.md#section]

## 允许修改的文件（硬边界）
- `path/to/file1.ts`
- `path/to/file2.ts`

## 不允许修改的文件
- 所有其他文件

## Context Package（agent 需要读取的上下文）
- `docs/03-agentic-architecture.md`（完整）
- `packages/contracts/src/xxx.schema.ts`（相关 schema）
- [其他具体文档或文件]

## Acceptance Criteria
- [ ] Given [条件], When [操作], Then [期望结果]
- [ ] pnpm typecheck passes
- [ ] pnpm test passes

## 验证命令
\`\`\`bash
pnpm typecheck
pnpm test
\`\`\`
```

### Issue 标签系统

| 标签 | 含义 | 何时使用 |
|------|------|----------|
| `phase:doc` | 文档阶段 | 项目文档、架构、ADR |
| `phase:contract` | 合约阶段 | schema 定义 |
| `phase:harness` | Harness 骨架 | orchestrator, policy, gate |
| `phase:adapter` | Agent 适配器 | gemini/claude/codex adapter |
| `phase:ui` | 界面层 | dashboard UI |
| `phase:infra` | 基础设施 | docker, postgres, temporal |
| `phase:verification` | 验证层 | eval, e2e, release |
| `agent:codex` | 由 Codex 执行 | |
| `agent:claude` | 由 Claude Code 执行 | |
| `agent:gemini` | 由 Gemini 执行 | |
| `agent:internal` | Harness 内部执行 | |
| `gate:human-approval` | 需要人工审批 | 4 个 gate 节点 |
| `status:needs-context` | 缺少 Context Package | 不能分配给 agent |
| `status:ai-ready` | 可以分配给 agent | Context Package 已完成 |
| `status:in-progress` | agent 正在执行 | |
| `status:needs-review` | 等待人工 review | |

---

## 4. Agent 执行规则

### Agent 开始工作前必须

1. ✅ 阅读 `.agents/AGENTS.md`（此 repo 的 agent 规则）
2. ✅ 阅读 issue 中指定的所有文档（Context Package）
3. ✅ 确认 Acceptance Criteria 完整可理解
4. ✅ 确认文件边界（allowed/denied paths）
5. ✅ 检查 issue 标签是 `status:ai-ready`（否则停止，说明 blocker）

### Agent 执行期间必须

- 只修改 issue 中明确列出的文件
- 每次修改后运行验证命令（不只是"大概应该能过"）
- 遇到 scope 不清楚的情况 → **停止，提 comment 说明 blocker**
- 不能自行扩展 scope（"顺便也改了..."是不允许的）

### Agent 完成后必须

在 PR 描述中提供：

```markdown
## Resolves #N

## Context Sources
- docs/03-agentic-architecture.md (Section 3: Agent 边界定义)
- packages/contracts/src/requirement.schema.ts

## Files Changed
- `path/to/file.ts` — [描述修改内容]

## Behavior Changed
- [描述行为变化]

## Tests Added
- [描述新增测试]

## Validation Evidence
\`\`\`
$ pnpm typecheck
✓ No errors

$ pnpm test
✓ 12 tests passed
\`\`\`

## Blocked Commands
- [列出因权限/策略被阻止的命令]

## Residual Risks
- [剩余风险]
```

---

## 5. 文档维护规则

| 文档 | 变更触发条件 | 变更需要谁审批 |
|------|-------------|---------------|
| `01-intent-brief.md` | 产品方向变化 | Product Owner |
| `02-outcome-card.md` | 成功指标变化 | Product Owner |
| `03-agentic-architecture.md` | 架构边界变化、新 ADR | System Architect |
| `04-system-blueprint.md` | 模块边界变化 | System Architect |
| `05-project-management-process.md`（本文档） | 流程变化 | Product Owner + Architect |
| `demo/requirement-package.yaml` | 需求变化 | Product Owner |
| `.agents/AGENTS.md` | agent 规则变化 | System Architect |

**规则：所有文档变更必须通过 PR，不允许直接 push to main。**

---

## 6. Sprint 节奏

| Sprint | 内容 | 预计时间 |
|--------|------|----------|
| Sprint 0 | 项目文档完成（当前阶段） | Day 1 |
| Sprint 1 | Contract schemas + Harness skeleton（mock agents） | Day 2-3 |
| Sprint 2 | Dashboard UI | Day 4-5 |
| Sprint 3 | 真实 Gemini agent 接入 + CanvasX | Day 6 |
| Sprint 4 | Graph + Workshop Preview + Verification | Day 7 |
| Demo Prep | Replay script + 演示彩排 | Day 8 |

---

## 7. 下一步

此文档确认后：

→ [04-system-blueprint.md](./04-system-blueprint.md)（模块边界和数据流）  
→ [demo/requirement-package.yaml](../demo/requirement-package.yaml)（标准化输入合约）  
→ `.agents/AGENTS.md`（agent 规则）  
→ 然后才能创建有效的 GitHub Issues（基于 Agent Task Graph）
