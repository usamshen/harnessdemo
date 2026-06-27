#!/usr/bin/env bash
# create-issues.sh — Create all GitHub issues for BoardX Agent Harness Demo
# Each issue maps to a task in the implementation plan.
# AI agents reference issues by number: "Resolves #N"

set -euo pipefail
REPO="usamshen/harnessdemo"

echo "Creating GitHub issues for $REPO..."

# ── EPIC 0: Project Setup ──────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 1: Contract-First Schema Definitions" \
  --label "day-1:contracts,type:contract" \
  --body "## Epic: Contract-First Schema Definitions

The entire Harness is built contract-first. No agent can run without a validated schema.
This epic covers all Zod schema files in \`packages/contracts/\`.

### Why contracts first?
- Natural language is ambiguous. Contracts are machine-verifiable.
- Acceptance criteria must become test oracles before implementation starts.
- Every artifact produced by any agent must validate against a schema.

### Child issues
See issues #2 through #8.

### Definition of Done
- All 6 schema files compile with \`pnpm typecheck\`
- \`demo/requirement-package.example.yaml\` validates against \`RequirementPackageSchema\`
- \`packages/contracts/src/index.ts\` exports all types"

# ── Day 1 Issues ───────────────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[#1.1] contracts: RequirementPackage Zod schema" \
  --label "day-1:contracts,type:contract,agent:internal" \
  --body "## Task: RequirementPackage Zod schema

**File**: \`packages/contracts/src/requirement.schema.ts\`
**Agent**: internal (already partially created)

### Context
The RequirementPackage is the primary input to the Harness.
Natural language \`raw_request\` is compiled into this structured contract.

### Schema Fields
\`\`\`
id: req-<slug>-v<N>
version: number
schema_version: 1
raw_request: string (≥20 chars)
product_goal: { one_sentence, business_value }
users: UserNeed[]
functional_requirements: FunctionalRequirement[] (with acceptance criteria)
non_functional_requirements: { deterministic_build, max_agent_iterations, ... }
target_stack: TargetStack
success_criteria: SuccessCriterion[]
content_hash?: string (set by Harness after normalization)
created_at: datetime
created_by: string
\`\`\`

### Acceptance Criteria
- [ ] Schema validates the example \`demo/requirement-package.example.yaml\`
- [ ] \`validateRequirementPackage()\` returns typed errors, not throws
- [ ] \`pnpm typecheck\` passes for this file
- [ ] FR-XXX format enforced by regex on functional_requirements.id

### Agent Instructions
1. Read \`packages/contracts/src/requirement.schema.ts\` (partial implementation exists)
2. Complete any missing fields
3. Export \`validateRequirementPackage()\` helper
4. Run: \`cd packages/contracts && pnpm typecheck\`"

gh issue create \
  --repo "$REPO" \
  --title "[#1.2] contracts: ReleasePackage Zod schema" \
  --label "day-1:contracts,type:contract,agent:internal" \
  --body "## Task: ReleasePackage Zod schema

**File**: \`packages/contracts/src/release.schema.ts\`
**Agent**: internal

### Context
The ReleasePackage is the primary output of the Harness.
It is the \"proof\" that a RequirementPackage has been implemented and verified.

### Schema Fields
\`\`\`
id: rel-<slug>-v<N>
requirement_id: string
status: 'passed' | 'failed' | 'partial'
source: { repo, base_commit, final_commit, branch, pr_url? }
runnable_artifacts: { dev_command, test_command, docker_compose? }
generated_capabilities: { canvas_commands, graph_runtime, agent_runtime, collaboration }
verification: { lint, typecheck, unit_tests, integration_tests, e2e_tests, architecture_rules }
human_approvals: HumanApproval[]
reproducibility: { requirement_hash, context_snapshot_hash, toolchain_lock_hash, output_artifact_hash }
trace: { workflow_run_id, agent_runs: AgentRunSummary[] }
created_at: datetime
\`\`\`

### Acceptance Criteria
- [ ] All fields compile with \`pnpm typecheck\`
- [ ] \`validateReleasePackage()\` helper exported
- [ ] Reproducibility hash fields are all required (not optional)
- [ ] \`human_approvals\` enforces at least 1 entry when status is 'passed'"

gh issue create \
  --repo "$REPO" \
  --title "[#1.3] contracts: AgentRun Zod schema" \
  --label "day-1:contracts,type:contract,agent:internal" \
  --body "## Task: AgentRun Zod schema

**File**: \`packages/contracts/src/agent-run.schema.ts\`
**Agent**: internal (already partially created)

### Context
Every agent execution must have an AgentRun contract.
The policy engine uses this to enforce HARD constraints (not prompt instructions).

### Schema Fields
\`\`\`
id: run-<slug>-NNN
workflow_run_id, requirement_id, task_id
agent_type: enum (12 types)
executor: codex | claude-code | gemini | mock | internal
input_artifacts: string[]
allowed_paths: string[]   ← HARD constraint via policy engine
denied_paths: string[]    ← HARD constraint, takes precedence
allowed_tools: AllowedTool[]
denied_command_patterns: string[]
required_outputs: string[]
exit_criteria: ExitCriterion[]
limits: { max_iterations, max_tokens?, timeout_ms }
\`\`\`

### Acceptance Criteria
- [ ] File compiles with \`pnpm typecheck\`
- [ ] All 12 agent_type enum values defined
- [ ] All 13 AllowedTool enum values defined
- [ ] \`validateAgentRun()\` helper exported"

gh issue create \
  --repo "$REPO" \
  --title "[#1.4] contracts: Artifact Zod schema" \
  --label "day-1:contracts,type:contract,agent:internal" \
  --body "## Task: Artifact Zod schema

**File**: \`packages/contracts/src/artifact.schema.ts\`
**Agent**: internal

### Context
All agent outputs enter the ArtifactStore as typed Artifacts.
Agents collaborate through artifacts, never through direct communication.

### Schema Fields
\`\`\`
id: artifact-<type>-<slug>-NNN
type: 'patch' | 'report' | 'plan' | 'spec' | 'review' | 'test' | 'release' | 'trace' | 'approval'
producer_agent: AgentType
requirement_id: string
task_id: string
content_hash: string (sha256)
file_path?: string
inline_content?: string
dependencies: string[]   (artifact ids)
validation: { schema_valid, boundary_valid, tests_passed }
created_at: datetime
\`\`\`

### Acceptance Criteria
- [ ] All type enum values present
- [ ] content_hash is required (not optional)
- [ ] dependencies is an array of artifact IDs (for provenance graph)
- [ ] \`validateArtifact()\` exported"

gh issue create \
  --repo "$REPO" \
  --title "[#1.5] contracts: CanvasCommand Zod schema" \
  --label "day-1:contracts,type:contract,agent:internal" \
  --body "## Task: CanvasCommand Zod schema

**File**: \`packages/contracts/src/canvas-command.schema.ts\`
**Agent**: internal

### Context
CanvasX commands are the ONLY way AI agents can modify canvas state.
The command schema is adapter-independent — Fabric.js is just one rendering adapter.

### Command Types (first version)
\`\`\`typescript
type CanvasCommand =
  | { id, type: 'createFrame', args: { frameId, title, x, y, width, height } }
  | { id, type: 'createSticky', args: { stickyId, frameId, text, x, y, color? } }
  | { id, type: 'connect', args: { fromId, toId, relation: 'depends_on'|'inspires'|'belongs_to' } }
  | { id, type: 'setLabel', args: { objectId, label } }
  | { id, type: 'deleteObject', args: { objectId, reason } }
\`\`\`

### Acceptance Criteria
- [ ] Discriminated union on \`type\` field
- [ ] \`CanvasCommandBatchSchema\` = array of CanvasCommand with min 1
- [ ] \`validateCanvasCommandBatch()\` exported
- [ ] \`pnpm typecheck\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#1.6] contracts: Graph schema (GraphNode + GraphEdge)" \
  --label "day-1:contracts,type:contract,agent:internal" \
  --body "## Task: Graph schema for React Flow adapter

**File**: \`packages/contracts/src/graph.schema.ts\`
**Agent**: internal

### Context
The graph runtime drives the React Flow visualization.
Persisted as renderer-neutral data (not React Flow internal state).

### Schema Fields
\`\`\`
GraphNode:
  id, type: 'task'|'phase'|'agent'|'human-approval'|'gate'
  label, description?
  position: { x, y }
  data: Record<string, unknown>
  status: 'pending'|'running'|'completed'|'failed'|'skipped'

GraphEdge:
  id, source, target
  type: 'sequence'|'dependency'|'data-flow'
  label?
  animated: boolean
\`\`\`

### Acceptance Criteria
- [ ] \`GraphSchema\` = { nodes: GraphNode[], edges: GraphEdge[] }
- [ ] \`validateGraph()\` exported
- [ ] Node status enum matches agent run status"

gh issue create \
  --repo "$REPO" \
  --title "[#1.7] contracts: index.ts — export all schemas and types" \
  --label "day-1:contracts,type:contract,agent:internal" \
  --body "## Task: contracts package index.ts

**File**: \`packages/contracts/src/index.ts\`
**Agent**: internal

### Task
Export everything from all 6 schema files so consumers can import from \`@harness/contracts\`.

\`\`\`typescript
export * from './requirement.schema.js';
export * from './release.schema.js';
export * from './agent-run.schema.js';
export * from './artifact.schema.js';
export * from './canvas-command.schema.js';
export * from './graph.schema.js';
\`\`\`

### Acceptance Criteria
- [ ] All schemas exported
- [ ] \`pnpm build\` produces \`dist/index.js\` and \`dist/index.d.ts\`
- [ ] No circular imports"

gh issue create \
  --repo "$REPO" \
  --title "[#1.8] demo: requirement-package.example.yaml (Design Sprint Workshop Agent)" \
  --label "day-1:contracts,type:contract,gate:human-approval" \
  --body "## Task: Demo RequirementPackage YAML

**File**: \`demo/requirement-package.example.yaml\`
**Gate**: Product Owner approval required after creation

### Content
Full RequirementPackage for:
> Create a BoardX Design Sprint Workshop Agent that generates frames, sticky notes, and a task graph from a workshop goal.

Must include:
- 4 FRs: FR-001 (goal input), FR-002 (canvas commands), FR-003 (task graph), FR-004 (collaboration)
- Each FR has ≥1 acceptance criterion (Given/When/Then format)
- target_stack matching the architecture plan
- success_criteria that can be automated as tests

### Acceptance Criteria
- [ ] File validates against RequirementPackageSchema (run validation script)
- [ ] content_hash computed and stored
- [ ] At least 4 FRs with full acceptance criteria
- [ ] success_criteria are machine-verifiable (have \`command\` field)"

# ── EPIC: Day 2 ────────────────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 2: Agent Harness Skeleton" \
  --label "day-2:harness,type:feature" \
  --body "## Epic: Agent Harness Skeleton

The Harness is the control plane. Agents are workers. This epic builds the skeleton
that lets mock agents run through the full 13-step workflow.

### Child issues: #10 through #16

### Definition of Done
- \`runHarness()\` with mock agents completes all 13 steps
- Gate pauses execution and waits for simulated human approval
- All artifacts are stored with content hashes
- Policy engine blocks a path-violation attempt"

gh issue create \
  --repo "$REPO" \
  --title "[#2.1] harness: orchestrator.ts — runHarness() main loop" \
  --label "day-2:harness,type:feature,agent:internal" \
  --body "## Task: Harness Orchestrator

**File**: \`packages/agent-harness/src/orchestrator.ts\`
**Agent**: internal (then Codex for refinement)

### Implementation
\`\`\`typescript
async function runHarness(input: HarnessInput): Promise<ReleasePackage>
\`\`\`

Implements the 13-step fixed DAG:
0. Intake → schema validation
1. Normalize Requirement → Product Owner gate
2. Product Spec → completeness check
3. Architecture → Architect gate
4. Task Decomposition → DAG validation
5. Context Build → context hash
6. Agent Assignment → policy validation
7. Parallel Implementation → path boundary check
8. Review → Reviewer gate
9. Integration → merge conflict check
10. Verification → all tests pass
11. Repair Loop (max N iterations)
12. Release Package → Final gate
13. Trace Persist → hash validation

### Key Constraints
- Steps are a FIXED DAG, not agent-determined
- Step 7 runs in parallel; step 8+ must converge
- Any gate failure stops the workflow (no silent continue)

### Acceptance Criteria
- [ ] All 13 steps in sequence
- [ ] Parallel step 7 uses Promise.all()
- [ ] Failed gate returns \`FailedReleasePackage\`, not throws
- [ ] Workflow run ID generated and threaded through all steps"

gh issue create \
  --repo "$REPO" \
  --title "[#2.2] harness: policy-engine.ts — hard path and tool constraints" \
  --label "day-2:harness,type:feature,agent:internal" \
  --body "## Task: Policy Engine

**File**: \`packages/agent-harness/src/policy-engine.ts\`

### Purpose
The policy engine is the HARD constraint layer.
Prompt instructions are soft. Policy engine is hard.

### Implementation
\`\`\`typescript
interface PolicyEngine {
  checkPathAccess(agentRun: AgentRun, filePath: string): PolicyDecision;
  checkToolAccess(agentRun: AgentRun, tool: AllowedTool): PolicyDecision;
  checkCommandAccess(agentRun: AgentRun, command: string): PolicyDecision;
  validateAgentOutput(agentRun: AgentRun, output: Artifact): PolicyDecision;
}
\`\`\`

### Rules to implement
\`\`\`yaml
# Per-agent allowed paths
codex-frontend: [apps/web/**, packages/contracts/**]
codex-canvas:   [packages/canvasx-runtime/**, packages/fabric-web-adapter/**]
gemini-test:    [**/*.test.ts, **/*.spec.ts, tests/**]
claude-review:  [read_only — no writes allowed]

# Denied commands
deny: [rm -rf, curl | sh, deploy, kubectl, terraform apply]
\`\`\`

### Acceptance Criteria
- [ ] \`checkPathAccess\` uses micromatch glob matching
- [ ] denied_paths take precedence over allowed_paths
- [ ] claude-review agent cannot write any file
- [ ] Returns structured PolicyDecision with reason (for trace)"

gh issue create \
  --repo "$REPO" \
  --title "[#2.3] harness: artifact-store.ts — content-addressed artifact storage" \
  --label "day-2:harness,type:feature,agent:internal" \
  --body "## Task: Artifact Store

**File**: \`packages/agent-harness/src/artifact-store.ts\`

### Purpose
All agent outputs enter the ArtifactStore. Artifacts are content-addressed.
First version uses local filesystem; interface is designed to swap to S3.

### Interface
\`\`\`typescript
interface ArtifactStore {
  put(artifact: Artifact): Promise<string>; // returns content_hash
  get(id: string): Promise<Artifact | null>;
  list(requirementId: string): Promise<Artifact[]>;
  computeHash(content: string): string; // sha256
}
\`\`\`

### Acceptance Criteria
- [ ] Artifacts stored as JSON files in \`.harness-artifacts/<run-id>/\`
- [ ] Content hash (sha256) computed and validated on read
- [ ] \`list(requirementId)\` returns all artifacts for a run
- [ ] Hash mismatch on read throws \`ArtifactCorruptionError\`"

gh issue create \
  --repo "$REPO" \
  --title "[#2.4] harness: gate-runner.ts — human-in-the-loop approval gates" \
  --label "day-2:harness,type:feature,agent:internal,gate:human-approval" \
  --body "## Task: Gate Runner

**File**: \`packages/agent-harness/src/gate-runner.ts\`

### Purpose
Gates pause workflow execution and wait for human approval.
This is how humans participate as architects, reviewers, and product owners.

### Gate Types
\`\`\`
product-owner-approval   → after Step 1 (requirement normalized)
architect-approval       → after Step 3 (architecture generated)
review-approval          → after Step 8 (patches reviewed)
final-release-approval   → after Step 12 (verification passed)
\`\`\`

### Interface
\`\`\`typescript
interface GateRunner {
  open(gate: GateType, payload: GatePayload): Promise<GateId>;
  poll(gateId: GateId): Promise<GateStatus>; // pending | approved | rejected
  close(gateId: GateId, decision: GateDecision): Promise<void>;
}
\`\`\`

### First version: file-based gates
Store gate state in \`.harness-gates/<run-id>/<gate-type>.json\`.
The web UI reads/writes this file to simulate real approval.

### Acceptance Criteria
- [ ] Gate opens and workflow pauses (returns GateId)
- [ ] Gate can be approved or rejected
- [ ] Rejection stops workflow and returns FailedReleasePackage
- [ ] Gate payload includes the artifact for human review"

gh issue create \
  --repo "$REPO" \
  --title "[#2.5] harness: worktree-manager.ts — isolated git worktree per agent" \
  --label "day-2:harness,type:feature,agent:internal" \
  --body "## Task: Worktree Manager

**File**: \`packages/agent-harness/src/worktree-manager.ts\`

### Purpose
Each agent runs in an isolated git worktree.
Agents cannot see each other's in-progress work.
Output is captured as a patch, not direct commits.

### Interface
\`\`\`typescript
interface WorktreeManager {
  create(runId: string, baseRef: string): Promise<WorktreeHandle>;
  patch(handle: WorktreeHandle): Promise<string>; // git diff output
  cleanup(handle: WorktreeHandle): Promise<void>;
}
\`\`\`

### Implementation Notes
- Use \`git worktree add\` to create isolated workspace
- Agent writes files in the worktree path
- \`git diff\` captures the patch
- \`git worktree remove\` cleans up after capture

### Acceptance Criteria
- [ ] Worktree created in \`.harness-worktrees/<run-id>/\`
- [ ] Patch captured with \`git diff HEAD\`
- [ ] Cleanup always runs (finally block)
- [ ] Policy engine path check uses worktree-relative paths"

gh issue create \
  --repo "$REPO" \
  --title "[#2.6] agent-adapters: mock-adapter.ts — deterministic fixture agent" \
  --label "day-2:harness,type:feature,agent:internal" \
  --body "## Task: Mock Agent Adapter

**File**: \`packages/agent-adapters/src/mock-adapter.ts\`

### Purpose
The mock adapter returns pre-built fixture artifacts.
This enables:
1. Full workflow testing without real API calls
2. Replay Mode (same input → same output hash)
3. Demo without API keys

### Interface
\`\`\`typescript
interface MockAdapter {
  run(agentRun: AgentRun): Promise<AgentRunResult>;
}
\`\`\`

### Behavior
- Read fixture from \`demo/fixtures/<agent-type>/<task-id>.json\`
- Return as an AgentRunResult with status: 'completed'
- Simulate realistic latency (configurable delay)
- Record trace entry for audit log

### Acceptance Criteria
- [ ] Returns fixture artifact when fixture exists
- [ ] Fails gracefully when fixture missing
- [ ] Configurable delay (default: 500ms per iteration)
- [ ] Full workflow runs end-to-end with only mock adapters"

# ── EPIC: Day 3 ────────────────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 3: Harness Dashboard UI" \
  --label "day-3:ui,type:feature" \
  --body "## Epic: Harness Dashboard UI

BoardX-native visualization of the agentic engineering process.
Uses Next.js + shadcn/ui + Tailwind + React Flow.

### Design Direction
- Dark glassmorphism (#0A0A0F background)
- Neon blue/purple gradient highlights
- CI/CD-style agent lanes
- React Flow dark theme for workflow graph
- Inter font (UI) + JetBrains Mono (code/hash/trace)

### Child issues: #18 through #24

### Definition of Done
- Dashboard renders the 5 key panels
- Requirement Card can accept input and generate a run
- Workflow Graph shows all 13 steps with status
- Approval Modal blocks on gate and can approve/reject"

gh issue create \
  --repo "$REPO" \
  --title "[#3.1] web: Next.js app scaffold with shadcn/ui + Tailwind" \
  --label "day-3:ui,type:feature,agent:codex" \
  --body "## Task: Next.js Web App Scaffold

**Directory**: \`apps/web/\`
**Agent**: Codex (frontend)

### Stack
- Next.js 15 (App Router)
- shadcn/ui component library
- Tailwind CSS
- TypeScript strict mode

### Required Setup
\`\`\`bash
# In apps/web/
pnpm dlx create-next-app@latest . --typescript --tailwind --app --no-src-dir
pnpm dlx shadcn@latest init
\`\`\`

### Design Tokens (add to globals.css)
\`\`\`css
:root {
  --bg-base: #0A0A0F;
  --bg-card: rgba(255,255,255,0.04);
  --border-glass: rgba(255,255,255,0.08);
  --accent-blue: #3B82F6;
  --accent-purple: #8B5CF6;
  --accent-green: #10B981;
  --accent-red: #EF4444;
  --accent-amber: #F59E0B;
  --font-mono: 'JetBrains Mono', monospace;
}
\`\`\`

### Fonts (layout.tsx)
- Inter (UI text) from Google Fonts
- JetBrains Mono (code/hash/trace)

### Acceptance Criteria
- [ ] \`pnpm dev\` starts without errors
- [ ] Dark background (#0A0A0F) on all pages
- [ ] shadcn/ui Button, Card, Badge, Dialog components available
- [ ] \`pnpm typecheck\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#3.2] web: RequirementCard — input panel with hash display" \
  --label "day-3:ui,type:feature,agent:codex" \
  --body "## Task: Requirement Card Component

**File**: \`apps/web/components/RequirementCard.tsx\`
**Agent**: Codex (frontend)

### Layout
\`\`\`
┌─────────────────────────────────────┐
│  Raw Request                   [?]  │
│  ┌───────────────────────────────┐  │
│  │ textarea (placeholder)        │  │
│  └───────────────────────────────┘  │
│                                     │
│  [Compile Requirement →]            │
│                                     │
│  ──── Compiled Package ────         │
│  ID:   req-workshop-agent-v1        │
│  Hash: sha256:abc123...             │
│  FRs:  4 requirements               │
│  Gate: ● Awaiting Product Owner     │
│  [Approve] [Reject]                 │
└─────────────────────────────────────┘
\`\`\`

### Behavior
- textarea accepts raw natural language input
- 'Compile Requirement' calls POST /api/harness/normalize
- Shows structured RequirementPackage summary after compilation
- Shows approval gate status with Approve/Reject buttons

### Acceptance Criteria
- [ ] Glassmorphism card style (bg: rgba(255,255,255,0.04), border: rgba(255,255,255,0.08))
- [ ] Hash displayed with monospace font, truncated with copy button
- [ ] Approval gate shows pending/approved/rejected with color indicators
- [ ] Loading state with animated spinner during compilation"

gh issue create \
  --repo "$REPO" \
  --title "[#3.3] web: AgentWorkflowGraph — React Flow 13-step DAG visualization" \
  --label "day-3:ui,type:feature,agent:codex" \
  --body "## Task: Agent Workflow Graph Component

**File**: \`apps/web/components/AgentWorkflowGraph.tsx\`
**Agent**: Codex (frontend)
**Deps**: \`reactflow\`

### Visualization
React Flow graph showing all 13 steps of the fixed DAG.
Nodes are color-coded by status:

\`\`\`
● pending    → gray (#6B7280)
● running    → blue (#3B82F6) with pulse animation
● completed  → green (#10B981)
● failed     → red (#EF4444)
● gate       → amber (#F59E0B) with lock icon
\`\`\`

### Node Layout (left to right)
\`\`\`
Intake → Normalize [GATE] → Spec → Architecture [GATE] → 
Tasks → Context → Assign → [Parallel: Codex|Gemini|Claude] → 
Review [GATE] → Integrate → Verify → Release [GATE] → Trace
\`\`\`

### Acceptance Criteria
- [ ] All 13 nodes rendered with correct connections
- [ ] Gate nodes have lock icon (🔒) and amber color
- [ ] Running nodes have CSS pulse animation
- [ ] Click on node shows artifact details panel
- [ ] Dark background with subtle grid pattern"

gh issue create \
  --repo "$REPO" \
  --title "[#3.4] web: AgentLanes — CI/CD pipeline progress view" \
  --label "day-3:ui,type:feature,agent:codex" \
  --body "## Task: Agent Lanes Component

**File**: \`apps/web/components/AgentLanes.tsx\`
**Agent**: Codex (frontend)

### Layout
\`\`\`
Agent                Status      Progress        Duration
─────────────────────────────────────────────────────────
📋 Product Spec      ✓ done      ████████████    2.3s
🏗️  Architect         ⏸ approval  ████████░░░░    waiting...
💻 Codex Frontend   ▶ running   ██████░░░░░░    1.2s
🧪 Gemini Tests      ▶ running   ████░░░░░░░░    0.8s
👀 Claude Review    ⋯ pending   ░░░░░░░░░░░░    —
\`\`\`

### Behavior
- Real-time progress updates via SSE or polling
- Gate (approval) state shows ⏸ with amber highlight on entire row
- Completed agents show output artifact count
- Click agent row to expand and see iteration log

### Acceptance Criteria
- [ ] All 12 agents shown with correct status icons
- [ ] Progress bar animates smoothly
- [ ] Gate rows highlighted with amber left border
- [ ] Duration timer running for active agents"

gh issue create \
  --repo "$REPO" \
  --title "[#3.5] web: ArtifactCanvas — clickable artifact cards with diff + trace" \
  --label "day-3:ui,type:feature,agent:codex" \
  --body "## Task: Artifact Canvas Component

**File**: \`apps/web/components/ArtifactCanvas.tsx\`
**Agent**: Codex (frontend)

### Card Layout
Each artifact is a clickable card:
\`\`\`
┌──────────────────────────────────┐
│ 📄 PRD.md                        │
│ Producer: product-spec-agent      │
│ Hash: abc123...       [copy]      │
│ Task: FR-001..FR-004              │
│ ✓ schema  ✓ boundary  ✓ tests    │
└──────────────────────────────────┘
\`\`\`

### Expanded View (click to open)
- File diff with syntax highlighting
- Dependency graph (which artifacts this depended on)
- Trace: model route, tokens used, iterations
- Human approval entry (if applicable)

### Artifact Types
\`\`\`
📄 spec (PRD, acceptance, architecture)
🔧 patch (code diff from agent)
🧪 test (test files generated)
👀 review (review report)
📦 release (release package JSON)
🔍 trace (complete audit log)
\`\`\`

### Acceptance Criteria
- [ ] All artifact types have distinct icons
- [ ] Content hash shown with copy button
- [ ] Click opens sheet/drawer with full content
- [ ] Dependency arrows shown as mini graph in drawer"

gh issue create \
  --repo "$REPO" \
  --title "[#3.6] web: ApprovalModal — human gate approve/reject UI" \
  --label "day-3:ui,type:feature,agent:codex,gate:human-approval" \
  --body "## Task: Approval Modal Component

**File**: \`apps/web/components/ApprovalModal.tsx\`
**Agent**: Codex (frontend)

### Layout
\`\`\`
┌──────────────────────────────────────────┐
│  🔒 Architecture Review Required         │
│  ─────────────────────────────────────   │
│  Gate: architect-approval                │
│  Run:  run-workshop-001                  │
│                                          │
│  Artifact: architecture.md               │
│  ┌──────────────────────────────────┐    │
│  │  # Architecture Decision          │   │
│  │  ## Canvas Layer                  │   │
│  │  ...                              │   │
│  └──────────────────────────────────┘    │
│                                          │
│  Comment (optional):                     │
│  ┌──────────────────────────────────┐    │
│  │                                  │    │
│  └──────────────────────────────────┘    │
│                                          │
│  [✗ Reject]             [✓ Approve →]   │
└──────────────────────────────────────────┘
\`\`\`

### Behavior
- Opens automatically when workflow hits a gate
- Approve calls POST /api/harness/gate/:id/approve
- Reject calls POST /api/harness/gate/:id/reject + stops workflow
- Shows artifact content in scrollable panel

### Acceptance Criteria
- [ ] Modal blocks UI with backdrop blur
- [ ] Approve button is green, Reject is red
- [ ] Comment field sent with approval decision
- [ ] Human role badge shown (Product Owner / Architect / Reviewer)"

gh issue create \
  --repo "$REPO" \
  --title "[#3.7] web: TraceViewer — provenance timeline for every artifact" \
  --label "day-3:ui,type:feature,agent:codex" \
  --body "## Task: Trace Viewer Component

**File**: \`apps/web/components/TraceViewer.tsx\`
**Agent**: Codex (frontend)

### Layout
Timeline view of all agent runs in a workflow:
\`\`\`
12:30:01 ● requirement-normalizer   2.1s   → requirement_package.yaml
12:30:03 ● product-spec-agent       8.3s   → PRD.md, acceptance.md
12:30:11 ⏸ [GATE] architect-approval        ← approved by @architect 12:31:05
12:31:06 ● architect-agent         12.4s   → architecture.md, ADR-001.md
12:31:18 ● task-planner-agent       3.2s   → task_graph.json
         ┣ ● codex-frontend-agent  18.6s   → patch.diff (apps/web)
         ┣ ● gemini-test-agent     11.2s   → tests.patch
         ┗ ● claude-review-agent    9.1s   → review.md
12:32:15 ⏸ [GATE] review-approval          ← approved by @reviewer 12:32:45
\`\`\`

### Acceptance Criteria
- [ ] Timeline sorted by started_at
- [ ] Parallel agents shown as branching tree
- [ ] Gate entries show approver + timestamp
- [ ] Click any entry to see artifact content
- [ ] Export trace as JSON button"

# ── EPIC: Day 4 ────────────────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 4: Real Agent Adapter (Gemini CLI)" \
  --label "day-4:agents,type:feature" \
  --body "## Epic: Real Agent Adapter Integration

Connect the first real AI agent: Gemini CLI.
Claude Code and Codex will be stubbed for now.

### Why Gemini first?
- Open source, no special account needed
- Works in terminal with \`gemini\` CLI
- Supports ReAct loop and file reading/writing

### Child issues: #26 through #28

### Definition of Done
- Gemini CLI generates a real canvas command patch
- Patch validated against CanvasCommandBatchSchema
- Policy engine blocks any attempt to write outside allowed_paths
- Trace records the real token usage and iteration count"

gh issue create \
  --repo "$REPO" \
  --title "[#4.1] agent-adapters: gemini-adapter.ts — Gemini CLI agent executor" \
  --label "day-4:agents,type:feature,agent:gemini" \
  --body "## Task: Gemini CLI Agent Adapter

**File**: \`packages/agent-adapters/src/gemini-adapter.ts\`
**Executor**: Gemini CLI (\`gemini\` command)

### How Gemini CLI Works
Gemini CLI uses a ReAct loop, reads/writes files, runs commands.
We invoke it with a crafted system prompt + task instructions as a shell subprocess.

### Implementation
\`\`\`typescript
async function runGeminiAgent(agentRun: AgentRun): Promise<AgentRunResult> {
  // 1. Write task prompt to temp file
  // 2. Set up worktree with allowed files only (policy engine)
  // 3. Invoke: gemini --yolo --model gemini-2.5-pro < task-prompt.md
  // 4. Capture stdout/stderr and file changes
  // 5. Run git diff to get patch
  // 6. Validate patch against policy (denied paths check)
  // 7. Return AgentRunResult
}
\`\`\`

### Prompt Construction
Build prompt from:
- System role (agent_type + role_description)
- Input artifact contents
- Output contract specification
- Allowed paths list (reminder, not hard constraint — policy engine is the hard constraint)
- Exit criteria

### Acceptance Criteria
- [ ] Gemini CLI invoked as subprocess
- [ ] stdout/stderr captured to trace log
- [ ] Policy engine validates all written files
- [ ] Any denied-path write causes run failure (not silent ignore)
- [ ] Token count extracted from Gemini CLI output"

gh issue create \
  --repo "$REPO" \
  --title "[#4.2] agent-adapters: claude-code-adapter.ts (stub)" \
  --label "day-4:agents,type:feature,agent:claude" \
  --body "## Task: Claude Code Adapter (Stub)

**File**: \`packages/agent-adapters/src/claude-code-adapter.ts\`

### Purpose
Stub implementation that logs 'Claude Code adapter not yet connected'
and returns a mock result. Will be replaced in a future sprint.

### Interface
Must implement the same \`AgentAdapter\` interface as gemini-adapter.

### Acceptance Criteria
- [ ] Implements \`AgentAdapter\` interface
- [ ] Logs clear 'STUB' warning
- [ ] Returns a valid AgentRunResult with status: 'completed' using mock fixture"

gh issue create \
  --repo "$REPO" \
  --title "[#4.3] agent-adapters: codex-adapter.ts (stub)" \
  --label "day-4:agents,type:feature,agent:codex" \
  --body "## Task: Codex CLI Adapter (Stub)

**File**: \`packages/agent-adapters/src/codex-adapter.ts\`

### Purpose
Stub implementation for Codex CLI. Identical pattern to claude-code-adapter stub.

### Acceptance Criteria
- [ ] Implements \`AgentAdapter\` interface
- [ ] Logs clear 'STUB' warning
- [ ] Returns valid AgentRunResult with mock fixture"

# ── EPIC: Day 5 ────────────────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 5: CanvasX Runtime Vertical Slice" \
  --label "day-5:canvasx,type:feature" \
  --body "## Epic: CanvasX Runtime Vertical Slice

CanvasX commands are the ONLY interface between AI agents and canvas state.
This epic builds the command runtime and Fabric.js web adapter.

### Key Principle
CanvasX is adapter-independent. Fabric.js is just one rendering adapter.
Future adapters: server-side layout, three.js, native canvas, etc.

### Child issues: #30 through #33

### Definition of Done
- \`createFrame\` / \`createSticky\` / \`connect\` commands execute correctly
- Fabric.js adapter renders all 3 command types in browser
- Invalid commands rejected by validator before execution"

gh issue create \
  --repo "$REPO" \
  --title "[#5.1] canvasx-runtime: command types and CanvasState model" \
  --label "day-5:canvasx,type:contract,agent:internal" \
  --body "## Task: CanvasX Runtime — Command Types

**Files**: 
- \`packages/canvasx-runtime/src/commands/index.ts\`
- \`packages/canvasx-runtime/src/types.ts\`

### Command Types (first version)
\`\`\`typescript
type CanvasCommand =
  | CreateFrameCommand
  | CreateStickyCommand
  | ConnectCommand
  | SetLabelCommand
  | DeleteObjectCommand

type CanvasState = {
  boardId: string;
  revision: number;
  objects: CanvasObject[];
}
\`\`\`

### Acceptance Criteria
- [ ] Discriminated union on \`type\` field
- [ ] All fields typed (no \`any\`)
- [ ] Matches schema in \`packages/contracts/src/canvas-command.schema.ts\`"

gh issue create \
  --repo "$REPO" \
  --title "[#5.2] canvasx-runtime: executor.ts — execute commands against CanvasState" \
  --label "day-5:canvasx,type:feature,agent:internal" \
  --body "## Task: CanvasX Command Executor

**File**: \`packages/canvasx-runtime/src/executor.ts\`

### Interface
\`\`\`typescript
function executeCommand(state: CanvasState, command: CanvasCommand): CommandResult
function executeCommandBatch(state: CanvasState, commands: CanvasCommand[]): BatchResult
\`\`\`

### CommandResult
\`\`\`
{ accepted: boolean, revision: number, changedObjectIds: string[], error?: string }
\`\`\`

### Business Rules
- createFrame: frameId must be unique, x/y/width/height must be positive
- createSticky: frameId must exist in state
- connect: both fromId and toId must exist in state
- deleteObject: objectId must exist in state, reason is required

### Acceptance Criteria
- [ ] All 5 command types implemented
- [ ] Business rules enforced (returns error, not throws)
- [ ] Revision incremented on each accepted command
- [ ] Unit tests for all command types and error cases"

gh issue create \
  --repo "$REPO" \
  --title "[#5.3] canvasx-runtime: validator.ts — command batch validation" \
  --label "day-5:canvasx,type:feature,agent:gemini" \
  --body "## Task: CanvasX Command Validator

**File**: \`packages/canvasx-runtime/src/validator.ts\`
**Agent**: Gemini (test agent writes tests for this)

### Purpose
Validate a command batch before execution.
Schema validation (Zod) + cross-command consistency (semantic).

### Checks
1. Each command validates against CanvasCommandSchema (from contracts)
2. createSticky references a frameId that exists in a createFrame in the same batch
3. connect references objectIds that exist (in state OR in batch)
4. No duplicate IDs within a batch

### Acceptance Criteria
- [ ] Returns ValidationResult with per-command errors
- [ ] Semantic cross-command checks (not just schema)
- [ ] Unit tests: valid batch, invalid schema, semantic violations"

gh issue create \
  --repo "$REPO" \
  --title "[#5.4] fabric-web-adapter: render-command.ts — Fabric.js renderer" \
  --label "day-5:canvasx,type:feature,agent:codex" \
  --body "## Task: Fabric.js Web Adapter

**File**: \`packages/fabric-web-adapter/src/render-command.ts\`
**Agent**: Codex (frontend)
**Deps**: \`fabric\` (v6)

### Purpose
Render CanvasX commands as Fabric.js objects on an HTML5 canvas.
Fabric.js is an ADAPTER — it must not leak into CanvasX runtime types.

### Implementation
\`\`\`typescript
function renderCommandBatch(
  canvas: fabric.Canvas,
  commands: CanvasCommand[]
): RenderResult

// Maps each command type to Fabric.js operations:
// createFrame → fabric.Rect with title label
// createSticky → fabric.Group (rect + text)
// connect → fabric.Line or fabric.Path with arrowhead
\`\`\`

### Acceptance Criteria
- [ ] All 3 primary command types render visually
- [ ] Fabric.js objects have correct position (x, y from command)
- [ ] Frame renders with title, rounded corners, subtle border
- [ ] Sticky renders with color, text, slight shadow
- [ ] Connector renders with arrow indicating direction"

# ── EPIC: Day 6 ────────────────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 6: Graph Runtime + Workshop Preview" \
  --label "day-6:graph-collab,type:feature" \
  --body "## Epic: Graph Runtime + Workshop Preview

Graph runtime drives the React Flow visualization of the agent workflow.
Workshop Preview shows the generated canvas output (single-user, no real-time sync).

> ⚠️ Scope decision: multi-user collaboration (Yjs/Redis awareness) is OUT of v1 demo.
> Goal is a simpler, more reliable single-user demo.

### Child issues: #6.1, #6.2, #6.3, #6.4

### Definition of Done
- Graph runtime generates task graph from architecture + PRD
- React Flow adapter renders the graph with correct node types
- Workshop Preview page shows canvas output from CanvasX commands
- User can enter a workshop goal and see frames + sticky notes rendered"

gh issue create \
  --repo "$REPO" \
  --title "[#6.1] graph-runtime: graph.ts — GraphNode and GraphEdge types" \
  --label "day-6:graph-collab,type:contract,agent:internal" \
  --body "## Task: Graph Runtime Types

**File**: \`packages/graph-runtime/src/graph.ts\`

### Types
\`\`\`typescript
type GraphNode = {
  id: string;
  type: 'task' | 'phase' | 'agent' | 'human-approval' | 'gate';
  label: string;
  description?: string;
  position: { x: number; y: number };
  data: Record<string, unknown>;
  status: 'pending' | 'running' | 'completed' | 'failed' | 'skipped';
}
\`\`\`

### Acceptance Criteria
- [ ] Matches graph.schema.ts from contracts package
- [ ] \`buildGraph(nodes, edges)\` helper exported
- [ ] \`addNode / addEdge / removeNode\` pure functions exported"

gh issue create \
  --repo "$REPO" \
  --title "[#6.2] graph-runtime: planner.ts — generate task graph from PRD + architecture" \
  --label "day-6:graph-collab,type:feature,agent:gemini" \
  --body "## Task: Graph Planner

**File**: \`packages/graph-runtime/src/planner.ts\`
**Agent**: Gemini

### Purpose
Generate a task graph from PRD + architecture artifacts.
This is what the Task Planner Agent produces.

### Implementation
\`\`\`typescript
function planGraph(input: {
  prd: string;
  architecture: string;
  requirements: FunctionalRequirement[];
}): Graph
\`\`\`

### For the Design Sprint demo, produces:
- Phase nodes: Understand, Define, Ideate, Prototype, Test
- Task nodes: one per FR
- Agent nodes: codex-frontend, gemini-test, claude-review
- Gate nodes: architect-approval, review-approval, final-approval
- Edges connecting phases → tasks → agents → gates

### Acceptance Criteria
- [ ] Returns valid Graph (validates against GraphSchema)
- [ ] At least 5 phase nodes for Design Sprint
- [ ] Gate nodes connected correctly
- [ ] Edges represent real dependencies"

gh issue create \
  --repo "$REPO" \
  --title "[#6.3] reactflow-web-adapter: graph-to-reactflow.ts" \
  --label "day-6:graph-collab,type:feature,agent:codex" \
  --body "## Task: React Flow Adapter

**File**: \`packages/reactflow-web-adapter/src/graph-to-reactflow.ts\`
**Agent**: Codex (frontend)
**Deps**: \`reactflow\`

### Purpose
Convert Graph runtime data to React Flow nodes/edges format.
React Flow is a rendering adapter; the Graph runtime is the source of truth.

### Implementation
\`\`\`typescript
function graphToReactFlow(graph: Graph): {
  nodes: ReactFlowNode[];
  edges: ReactFlowEdge[];
}
\`\`\`

### Node visual mapping
\`\`\`
task → rounded rect, blue
phase → large rect, purple
agent → circle, color by executor (codex=amber, gemini=green, claude=blue)
gate → diamond, amber
human-approval → hexagon, red
\`\`\`

### Acceptance Criteria
- [ ] All 5 node types have distinct visual styles
- [ ] Status colors applied correctly
- [ ] Animated edges for 'running' state
- [ ] dagre auto-layout applied"

gh issue create \
  --repo "$REPO" \
  --title "[#6.4] web: WorkshopPreview page — single-user canvas output display" \
  --label "day-6:graph-collab,type:feature,agent:codex" \
  --body "## Task: Workshop Preview Page

**File**: \`apps/web/app/preview/[runId]/page.tsx\`
**Agent**: Codex (frontend)

### Purpose
Show the output of the Workshop Agent in a single-user canvas view.
No real-time sync needed — this is a read-only preview of generated content.

### Layout
\`\`\`
┌─────────────────────────────────────────────────────────┐
│  Workshop Preview: Design Sprint                         │
│  Run: run-workshop-001 · Released: 12:45:03              │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ┌── Understand ──┐  ┌── Define ──┐  ┌── Ideate ──┐    │
│  │ 📝 User needs  │  │ 📝 HMW?    │  │ 💡 Ideas    │   │
│  │ 📝 Research    │  │ 📝 Goals   │  │ 💡 Concepts │   │
│  └────────────────┘  └───────────┘  └────────────┘    │
│                                                         │
│  Generated: 5 frames · 22 sticky notes · 3 connectors  │
└─────────────────────────────────────────────────────────┘
\`\`\`

### Behavior
1. Load release_package.json from the run
2. Extract canvas_commands from generated_capabilities
3. Execute CanvasX commands through Fabric.js adapter
4. Display result in a read-only Fabric.js canvas
5. Show stats: frame count, sticky count, connector count

### Workshop Goal Input
Also show a simple input form to trigger a new generation:
\`\`\`
Enter workshop goal: [                              ] [Generate]
\`\`\`
On submit, call POST /api/workshop/generate and re-render.

### Acceptance Criteria
- [ ] Canvas renders all createFrame, createSticky, connect commands
- [ ] Stats bar shows correct counts
- [ ] At least 5 frames and 20 stickies from example requirement
- [ ] Goal input triggers new generation (calls harness run)
- [ ] No Yjs or WebSocket dependencies"

# ── EPIC: Day 7 ────────────────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 7: Verification + Release Package + Infra" \
  --label "day-7:verification,type:feature" \
  --body "## Epic: Verification + Release Package + Infra

The final layer: automated verification, release package generation,
Temporal workflow, infra, and demo replay script.

### Child issues: #42 through #50

### Definition of Done
- `pnpm test && pnpm typecheck && pnpm lint` all pass
- Release package includes all required artifacts
- Temporal workflow runs full requirement→release flow
- docker-compose starts all infra services
- Demo replay script runs in < 5 minutes"

gh issue create \
  --repo "$REPO" \
  --title "[#7.1] evals: acceptance-eval.ts — verify against success_criteria" \
  --label "day-7:verification,type:feature,agent:gemini" \
  --body "## Task: Acceptance Evaluator

**File**: `packages/evals/src/acceptance-eval.ts`
**Agent**: Gemini (test agent)

### Purpose
Run each SuccessCriterion from RequirementPackage against the generated artifacts.

### Implementation
```typescript
async function runAcceptanceEval(
  requirement: RequirementPackage,
  releasePackage: ReleasePackage,
  workdir: string
): Promise<EvalReport>
```

### EvalReport
\`\`\`
{
  requirement_id,
  passed: boolean,
  criteria_results: CriterionResult[],
  score: number (0-100),
  timestamp
}
\`\`\`

### Criteria execution
- \`automated: true, command\` → shell exec, check exit code
- \`assertion\` → evaluate JS expression
- \`automated: false\` → require human approval in gate

### Acceptance Criteria
- [ ] All automated criteria executed as shell commands
- [ ] Score = (passed criteria / total criteria) * 100
- [ ] Report written to ArtifactStore
- [ ] Failure details include stdout/stderr"

gh issue create \
  --repo "$REPO" \
  --title "[#7.2] workflows: Temporal requirement-to-release workflow" \
  --label "day-7:verification,type:feature,agent:internal" \
  --body "## Task: Temporal Durable Workflow

**File**: \`packages/workflows/temporal/src/requirement-to-release.workflow.ts\`
**Deps**: \`@temporalio/workflow\`, \`@temporalio/activity\`

### Purpose
Wrap the Harness orchestrator in Temporal for crash recovery + checkpoint.
If the process dies mid-workflow, Temporal replays from the last checkpoint.

### Workflow Definition
\`\`\`typescript
export async function requirementToReleaseWorkflow(
  input: HarnessInput
): Promise<ReleasePackage>
\`\`\`

### Activities (one per workflow step)
Each activity corresponds to one step in the 13-step DAG:
- normalizeRequirement, generateProductSpec, generateArchitecture
- planTasks, buildContext, assignAgents, runParallelAgents
- reviewPatches, integratePatches, runVerification
- repairLoop, buildReleasePackage, persistTrace

### Acceptance Criteria
- [ ] Workflow registered with Temporal worker
- [ ] Each activity has retry policy (3 attempts, exponential backoff)
- [ ] Gate activities use \`condition()\` to wait for human approval signal
- [ ] Workflow ID = \`harness-\${requirement.id}-\${timestamp}\`"

gh issue create \
  --repo "$REPO" \
  --title "[#7.3] infra: docker-compose.yml — all required services" \
  --label "day-7:verification,type:infra,agent:internal" \
  --body "## Task: Docker Compose Infrastructure

**File**: \`infra/docker-compose.yml\`

### Services to include
\`\`\`yaml
services:
  postgres:
    image: apache/age:latest   # PostgreSQL + Apache AGE + pgvector
    ports: [5432:5432]
    env: POSTGRES_DB, POSTGRES_USER, POSTGRES_PASSWORD
    volumes: [./postgres/init.sql:/docker-entrypoint-initdb.d/init.sql]

  redis:
    image: redis:7-alpine
    ports: [6379:6379]

  minio:
    image: minio/minio
    ports: [9000:9000, 9001:9001]  # API + Console
    command: server /data --console-address :9001

  temporal:
    image: temporalio/auto-setup:1.24
    ports: [7233:7233]
    depends_on: [postgres]

  temporal-ui:
    image: temporalio/ui:2.28
    ports: [8080:8080]
    depends_on: [temporal]

  yjs-server:
    image: node:22-alpine
    # runs y-websocket server
    ports: [1234:1234]
\`\`\`

### Acceptance Criteria
- [ ] \`docker compose up -d\` starts all services
- [ ] postgres has AGE and pgvector extensions initialized
- [ ] Temporal UI accessible at http://localhost:8080
- [ ] MinIO console at http://localhost:9001
- [ ] Health checks defined for postgres, redis, temporal"

gh issue create \
  --repo "$REPO" \
  --title "[#7.4] infra: postgres/init.sql — AGE + pgvector schema" \
  --label "day-7:verification,type:infra,agent:internal" \
  --body "## Task: PostgreSQL Init Script

**File**: \`infra/postgres/init.sql\`

### Content
\`\`\`sql
-- Enable extensions
CREATE EXTENSION IF NOT EXISTS age;
CREATE EXTENSION IF NOT EXISTS vector;

-- Harness tables
CREATE TABLE requirement_packages (id TEXT PRIMARY KEY, data JSONB, created_at TIMESTAMPTZ);
CREATE TABLE release_packages (id TEXT PRIMARY KEY, requirement_id TEXT, data JSONB, created_at TIMESTAMPTZ);
CREATE TABLE artifacts (id TEXT PRIMARY KEY, run_id TEXT, type TEXT, content_hash TEXT, data JSONB, created_at TIMESTAMPTZ);
CREATE TABLE workflow_runs (id TEXT PRIMARY KEY, requirement_id TEXT, status TEXT, started_at TIMESTAMPTZ, completed_at TIMESTAMPTZ);
CREATE TABLE human_approvals (id TEXT PRIMARY KEY, run_id TEXT, gate_type TEXT, decision TEXT, approved_by TEXT, comment TEXT, timestamp TIMESTAMPTZ);

-- AGE graph for ontology
SELECT create_graph('boardx_ontology');

-- pgvector for semantic search
CREATE TABLE embeddings (id TEXT, content TEXT, embedding vector(1536), metadata JSONB);
CREATE INDEX ON embeddings USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);
\`\`\`

### Acceptance Criteria
- [ ] All extensions enabled without error
- [ ] All tables created
- [ ] AGE graph created
- [ ] pgvector index created"

gh issue create \
  --repo "$REPO" \
  --title "[#7.5] prompts: all 5 agent system prompts" \
  --label "day-7:verification,type:contract,agent:internal" \
  --body "## Task: Agent System Prompts

**Files**:
- \`prompts/product-spec-agent.md\`
- \`prompts/architect-agent.md\`
- \`prompts/canvas-agent.md\`
- \`prompts/test-agent.md\`
- \`prompts/review-agent.md\`

### Each prompt must include
1. **Role** — who this agent is and what it owns
2. **Context** — what input artifacts to read
3. **Output contract** — exact schema the output must conform to
4. **Constraints** — what this agent MUST NOT do
5. **Allowed paths** — reminder (not hard constraint, policy engine enforces)
6. **Output format** — with examples
7. **Self-check** — checklist before submitting output

### Example structure
\`\`\`markdown
# Canvas Agent — System Prompt

## Role
You are the CanvasX agent. Your only job is to generate valid CanvasCommand arrays
from a workshop plan. You do not write application code. You do not modify tests.

## Input Artifacts
- workshop_plan.md (from product-spec-agent)
- canvas-command.schema.ts (the exact Zod schema you must conform to)

## Output Contract
A JSON object: { commands: CanvasCommand[], rationale: string }
The commands array MUST validate against CanvasCommandBatchSchema.

## Constraints
- NEVER write to app code files
- NEVER generate commands for objects not in the workshop plan
- NEVER use objectIds that aren't defined in this batch or existing state
\`\`\`

### Acceptance Criteria
- [ ] All 5 prompts follow the required structure
- [ ] Each prompt references its specific output schema
- [ ] Constraints section explicitly states what the agent must NOT do"

gh issue create \
  --repo "$REPO" \
  --title "[#7.6] demo: demo-script.md — 20-step live demo walkthrough" \
  --label "day-7:verification,gate:human-approval" \
  --body "## Task: Demo Script

**File**: \`demo/demo-script.md\`

### Content
Full 20-step demo walkthrough:
1. Open BoardX Agent Harness Dashboard
2. Enter raw request in Requirement Card
3. Click 'Compile Requirement' → show hash
4. Product Owner clicks Approve → workflow starts
5. Workflow Graph animates: Spec → Architecture...
6. Architect Agent generates architecture.md
7. Human Architect reviews in Approval Modal → Approve
8. Harness assigns: Codex=frontend, Gemini=tests, Claude=review
9. Agent Lanes show parallel progress
10. Codex generates frontend patch → Artifact Card shows diff
11. Gemini generates tests → test_report.json
12. Claude reviews → review.md with findings
13. Integration Agent merges patches
14. Verification runs: lint ✓ typecheck ✓ unit ✓ e2e ✓
15. Release Package generated
16. Final Approval Modal → Product Owner approves
17. Preview: Workshop Agent mini-app
18. User enters workshop goal → canvas renders
19. frames + sticky notes + task graph appear
20. Trace Viewer: full provenance of every artifact

### Also include
- **Replay Mode** demo: same input → same hash
- **Talking points** for each step
- **Fallback** if any step fails

### Acceptance Criteria
- [ ] All 20 steps documented
- [ ] Each step has 1-sentence talking point
- [ ] Fallback/contingency for live demo failures
- [ ] Total demo estimated at 8-12 minutes"

gh issue create \
  --repo "$REPO" \
  --title "[#7.7] e2e: playwright tests for full harness flow" \
  --label "day-7:verification,type:feature,agent:gemini" \
  --body "## Task: Playwright E2E Tests

**Files**: \`apps/web/tests/e2e/\`
**Agent**: Gemini (test agent)

### Test Scenarios
1. **Requirement Compilation**
   - Enter raw request → Click Compile → RequirementPackage shown with hash

2. **Gate Approval Flow**
   - Start workflow → Gate opens → Click Approve → Workflow continues

3. **Canvas Rendering**
   - Generate workshop plan → Canvas shows ≥5 frames and ≥20 stickies

4. **Workflow Graph Status Updates**
   - All 13 nodes visible → Running nodes have pulse animation → Completed nodes turn green

5. **Artifact Trace**
   - Open Trace Viewer → All agent runs listed → Click artifact → Content shown

### Acceptance Criteria
- [ ] All 5 test scenarios pass
- [ ] Tests use \`@playwright/test\` with TypeScript
- [ ] Tests run with \`pnpm playwright test\`
- [ ] Screenshot on failure
- [ ] \`CI=true\` compatible (headless)"

gh issue create \
  --repo "$REPO" \
  --title "[#7.8] readme: project README and AGENTS.md for harnessdemo" \
  --label "day-7:verification,type:infra,agent:internal" \
  --body "## Task: README + AGENTS.md

**Files**:
- \`README.md\` — project overview, quick start, architecture diagram
- \`.agents/AGENTS.md\` — rules for AI agents working in this repo

### README sections
1. What is BoardX Agent Harness Demo?
2. Architecture (7-layer diagram)
3. Quick Start (docker-compose up + pnpm dev)
4. The 13-step workflow
5. Agent Boundary Rules
6. Replay Mode vs Fresh Agent Mode
7. Contributing / Running Tests

### AGENTS.md must include
- File scope rules (allowed/denied per agent type)
- Required artifacts before any implementation
- Validation commands
- Stop conditions

### Acceptance Criteria
- [ ] README explains the demo in < 5 minutes of reading
- [ ] Mermaid architecture diagram renders in GitHub
- [ ] AGENTS.md follows same pattern as Boardx-next/.agents/AGENTS.md
- [ ] Quick start works on a fresh clone"

echo ""
echo "✅ All GitHub issues created successfully!"
echo "📋 View at: https://github.com/usamshen/harnessdemo/issues"
