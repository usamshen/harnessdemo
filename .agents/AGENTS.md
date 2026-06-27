# AGENTS.md — BoardX Agent Harness Demo

> **此文件是所有 AI Agent（Codex、Claude Code、Gemini、Antigravity 等）进入此 repo 前必须读取的规则文档。**
> 未阅读此文档，不得开始任何实现工作。

---

## 1. 项目背景（必读）

此项目是一个 **standalone harnessdemo**，独立于 Boardx-next monorepo。
目的是展示 Contract-First Agentic Engineering 的完整流程。

在开始任何任务之前，你必须阅读以下文档：

1. `docs/01-intent-brief.md` — 为什么构建这个
2. `docs/02-outcome-card.md` — 成功标准
3. `docs/03-agentic-architecture.md` — **最重要**：agent 边界定义
4. `docs/04-system-blueprint.md` — 模块结构和依赖关系
5. 你的 issue 中指定的 Context Package 文件

---

## 2. 最重要的规则（违反即停止）

### ❌ 禁止规则（任何 agent 都不能做）

1. **不能修改 issue 中未明确列出的文件**
   - 即使你认为"顺便改一下更好"
   - 只改 issue 中明确说明的文件

2. **不能自行扩展任务范围（scope creep）**
   - "顺便也重构了..."是不允许的
   - 如果发现必要的额外工作，停止并在 issue 评论中说明

3. **不能绕过 Acceptance Criteria**
   - 不能因为"大概能过"就跳过验证命令
   - 每条 Acceptance Criteria 都必须有具体的测试证据

4. **不能修改 contracts 包中的 schema，除非 issue 明确要求**
   - `packages/contracts/src/*.schema.ts` 是其他所有模块的基础
   - 修改 schema 需要架构师审批

5. **不能执行被 Policy Engine 拒绝的命令**
   - 即使你"知道"这样做会更快
   - 记录你需要但被拒绝的命令，在 PR 中说明

6. **不能在 PR 中说 "should work" 或 "probably works"**
   - 必须提供实际运行验证命令的输出作为证据

---

## 3. Agent 文件边界（硬约束）

以下是 Policy Engine 强制执行的边界。违反边界 = 任务失败。

### Codex Frontend Agent
```
✅ 允许修改: apps/web/**
✅ 允许修改: packages/contracts/**  (仅读取，不修改 schema)
❌ 禁止修改: packages/agent-harness/**
❌ 禁止修改: packages/agent-adapters/**
❌ 禁止修改: packages/canvasx-runtime/**  (除非 issue 明确说明)
❌ 禁止修改: infra/**
❌ 禁止修改: prompts/**
```

### Codex Canvas Agent
```
✅ 允许修改: packages/canvasx-runtime/**
✅ 允许修改: packages/fabric-web-adapter/**
❌ 禁止修改: apps/web/**  (除 canvas 相关组件)
❌ 禁止修改: packages/agent-harness/**
❌ 禁止修改: infra/**
```

### Gemini Test Agent
```
✅ 允许修改: **/*.test.ts
✅ 允许修改: **/*.spec.ts
✅ 允许修改: tests/**
✅ 允许读取: 所有文件（测试用）
❌ 禁止修改: 任何非测试文件
❌ 禁止修改: docs/**
❌ 禁止修改: prompts/**
```

### Claude Review Agent
```
✅ 允许读取: 所有文件
❌ 禁止修改: 任何文件（纯 read-only）
输出: review.md（仅通过 artifact store，不直接写文件）
```

### Internal / Harness Agents
```
✅ 允许修改: packages/agent-harness/**
✅ 允许修改: packages/agent-adapters/**
✅ 允许修改: packages/evals/**
✅ 允许修改: packages/workflows/**
✅ 允许修改: infra/**
✅ 允许修改: prompts/**
❌ 禁止修改: packages/contracts/src/*.schema.ts  (除非明确 issue)
❌ 禁止修改: apps/web/**  (仅 harness 逻辑，不改 UI)
```

---

## 4. 验证命令（在提交 PR 前必须运行）

```bash
# 必须全部通过
pnpm typecheck       # TypeScript 类型检查（0 errors）
pnpm lint            # ESLint（0 errors，warnings 需要在 PR 中说明）
pnpm test            # 单元测试（0 failures）
pnpm playwright test # E2E 测试（仅在 UI 相关 issue 时运行）
```

如果任何命令失败，**不得提交 PR**。先修复，再提交。

---

## 5. PR 描述模板（必须使用）

```markdown
## Resolves #[ISSUE_NUMBER]

## Summary
[一句话描述做了什么]

## Context Sources Read
- docs/03-agentic-architecture.md (Section X)
- [其他读取的文档]

## Files Changed
- `path/to/file.ts` — [修改原因]

## Acceptance Criteria Evidence

### AC1: [acceptance criteria 描述]
\`\`\`
$ [验证命令]
[实际输出]
\`\`\`
Status: ✅ PASS / ❌ FAIL

### AC2: ...

## Blocked Commands (Policy Engine)
- [列出因 policy 被阻止的命令，及原因]

## Risks / Residual Issues
- [剩余风险]
```

---

## 6. 遇到阻塞情况时

如果你遇到以下情况，**立即停止，在 issue 中评论说明阻塞**：

- 需要修改 issue 未列出的文件
- issue 描述不清楚，无法确定期望行为
- Acceptance Criteria 相互矛盾
- 依赖的 package/module 还未完成（被 blocked）
- Policy Engine 阻止了你认为必要的操作

**评论格式：**
```
🚫 BLOCKED: [描述阻塞原因]
需要：[需要什么才能继续]
当前状态：[你已经完成的部分]
```

---

## 7. TypeScript 规范

- `strict: true`（参见 `tsconfig.base.json`）
- `exactOptionalPropertyTypes: true`
- 不允许 `any`（使用 `unknown` + type guard）
- Zod schema 和 TypeScript type 必须一致（type = z.infer<typeof Schema>）
- 不允许 `// @ts-ignore` 或 `// @ts-expect-error`（除非有 approved exception issue）

---

## 8. 提交信息格式

```
<type>(<scope>): <description>

Resolves #N
```

类型（type）：
- `feat` — 新功能
- `fix` — bug 修复
- `refactor` — 重构
- `test` — 测试
- `docs` — 文档
- `chore` — 工具/配置
- `contract` — schema 变更（需架构师审批）

范围（scope）：包名或模块名，例如：
- `contracts`, `agent-harness`, `canvasx-runtime`, `web`, `infra`

示例：
```
feat(canvasx-runtime): add createSticky command executor

Resolves #32
```

---

## 9. 文档变更规则

- `docs/` 下所有文档的修改必须通过 PR
- PR 标题使用 `docs:` 前缀
- 架构文档变更需要 System Architect review
- 此 `AGENTS.md` 的变更需要 Product Owner + System Architect 双重 review
