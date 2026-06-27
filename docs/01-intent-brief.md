# BoardX Agent Harness Demo — Intent Brief

**文档类型**: Intent Brief（意图说明书）
**状态**: Draft → 需 Product Owner 确认
**版本**: v1
**创建日期**: 2026-06-27

---

## 1. 背景与动机

BoardX 正在从"可视化协作白板"演进为"agent-native 工作空间"。
在这个演进过程中，我们需要一套清晰的工程架构来回答一个核心问题：

> **如果输入是"需求"，输出是"可工作的软件"，中间的过程如何被约束、验证、可审计、可重复？**

当前市场上的 AI 编码工具（Codex、Claude Code、Gemini）都能写代码，
但没有一个回答了"如何让多个 AI agent 在明确边界内协作、人类在关键节点参与决策、
交付结果可以 100% 被验证和重复"这个工程问题。

BoardX Agent Harness Demo 是对这个问题的第一个工程答案。

---

## 2. 我们要解决的核心问题

### 问题 1：需求不可执行
现有 AI 编码工作流的输入是一句自然语言 prompt。
Prompt 是模糊的、不可验证的、不可版本化的。
**→ 我们需要把需求变成机器可读的结构化合约。**

### 问题 2：Agent 边界不清晰
多个 AI agent 协作时，没有明确的职责边界。
Agent A 可以修改 Agent B 负责的文件，导致冲突和不可预测性。
**→ 我们需要每个 agent 有严格的 allowed/denied 路径和工具边界。**

### 问题 3：人类参与时机不对
要么人类参与太多（逐行审查）效率低，要么参与太少（完全信任 AI）风险高。
**→ 我们需要在关键决策节点（架构、风险、发布）设置人工 checkpoint。**

### 问题 4：结果不可重复
每次运行 AI agent 可能产生不同结果，无法保证"相同输入→相同质量输出"。
**→ 我们需要确定性的验证门控：agent 可以是概率性的，gate 必须是确定性的。**

---

## 3. 产品目标（一句话）

> 用 BoardX 作为可视化工作空间，展示一个 **Requirement → Verified Working Software**
> 的端到端 agentic 工程流程，让每一步都可观察、可审批、可审计、可重放。

---

## 4. 用户是谁

### Primary User: Engineering Leader / CTO
- 正在评估是否引入 agentic 工程流程
- 关心：边界控制、质量保证、人类参与点、可审计性
- 需要：一个可以现场演示的完整流程，而不只是"AI 写了一些代码"

### Secondary User: AI Product Manager / System Architect  
- 负责定义需求、审批架构、确认发布
- 关心：需求是否被正确理解、架构边界是否清晰
- 需要：结构化的需求和架构文档，而不是口头 prompt

### Tertiary User: Codex / Claude Code / Gemini Agent
- 执行具体的编码、测试、审查任务
- 关心：任务是否有清晰的边界、输入和输出是否明确
- 需要：严格定义的 Agent Run Contract 和 Artifact 规范

---

## 5. 非目标（明确排除）

- ❌ 不是"哪个 AI 模型写代码更好"的比较
- ❌ 不是"全自动无人类参与"的 AI 软件工厂
- ❌ 不是通用的 CI/CD pipeline 替代品
- ❌ 不是多人实时协作演示（v1 范围外）
- ❌ 不是生产级别的完整 BoardX 系统

---

## 6. 成功标准（Product Owner 验收）

演示结束后，观察者应该能说：

1. ✅ "我看到了从自然语言需求到结构化合约的转换"
2. ✅ "我看到了 3 个不同 AI agent 在各自边界内工作"
3. ✅ "我看到了 4 个人工审批节点"
4. ✅ "我看到了所有生成代码通过了自动化测试"
5. ✅ "我看到了完整的 trace，知道每一行代码由谁生成、经过了什么验证"
6. ✅ "我用同一个输入重新运行，得到了通过相同测试的等价软件"

---

## 7. 范围决策

| 决策 | 选择 | 原因 |
|------|------|------|
| 多人协作 | ❌ v1 不做 | 增加演示复杂度，分散注意力 |
| 独立 repo | ✅ 是 | demo 必须 standalone 运行，不依赖 Boardx-next |
| 真实 agent 优先接入 | Gemini CLI | 开源，本地可运行，无需特殊 API |
| 复现模式 | Replay Mode 优先 | 确保演示稳定性（100% 可重复） |
| demo 需求 | Design Sprint Workshop Agent | 覆盖完整 target stack |

---

## 8. 下一步

Product Owner 确认此文档后，进入：

→ [02-outcome-card.md](./02-outcome-card.md)（定义可测量的成功指标）
