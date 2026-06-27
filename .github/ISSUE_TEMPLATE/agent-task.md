---
name: Agent Task Issue
about: 由 Agent Task Graph 派生的 AI agent 任务 issue
title: '[module] task description'
labels: ''
assignees: ''
---

## 背景

> 引用架构文档的具体章节（必填）

参见：[docs/04-system-blueprint.md](../docs/04-system-blueprint.md) — Section X

## 任务描述

[一句话清晰描述]

## Agent 分配

- **执行者**: `codex` / `claude-code` / `gemini` / `internal`
- **关联架构**: `docs/03-agentic-architecture.md` Section X

## 允许修改的文件（硬边界）

```
packages/xxx/**
```

## 不允许修改的文件

所有未列出的文件。

## Context Package（开始前必须读取）

- [ ] `docs/03-agentic-architecture.md`
- [ ] `packages/contracts/src/xxx.schema.ts`（相关 schema）
- [ ] [其他具体文档]

## Acceptance Criteria

- [ ] Given [...], When [...], Then [...]
- [ ] `pnpm typecheck` passes
- [ ] `pnpm test` passes

## 验证命令

```bash
pnpm typecheck
pnpm test --filter @harness/xxx
```

## 依赖

- Blocked by: #N (如有)
- Blocks: #M (如有)
