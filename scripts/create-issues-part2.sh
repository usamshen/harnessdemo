#!/usr/bin/env bash
# create-issues-part2.sh — Create remaining issues (#26 onward)
set -euo pipefail
REPO="usamshen/harnessdemo"
echo "Creating remaining GitHub issues (#26+) for $REPO..."

# ── Day 4: Real Agent Adapters ────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[#4.1] agent-adapters: gemini-adapter.ts — Gemini CLI agent executor" \
  --label "day-4:agents,type:feature,agent:gemini" \
  --body "## Task: Gemini CLI Agent Adapter

**File**: \`packages/agent-adapters/src/gemini-adapter.ts\`
**Executor**: Gemini CLI (\`gemini\` command)
**Issue**: Implements #25

### How Gemini CLI Works
Gemini CLI uses a ReAct loop, reads/writes files, runs commands.
We invoke it as a shell subprocess with a crafted task prompt.

### Implementation
\`\`\`typescript
async function runGeminiAgent(agentRun: AgentRun): Promise<AgentRunResult> {
  // 1. Write task prompt to temp file (from input_artifacts + role_description)
  // 2. Set up worktree with allowed files only (policy engine pre-validates)
  // 3. Invoke: gemini --yolo --model gemini-2.5-pro < task-prompt.md
  // 4. Capture stdout/stderr → trace log
  // 5. Run git diff to get patch
  // 6. Policy engine post-validates all written files (denied paths check)
  // 7. Return AgentRunResult with patch as artifact
}
\`\`\`

### Prompt Construction
Build prompt from:
- System role (\`agent_type\` + \`role_description\` from AgentRun)
- Input artifact contents (read from ArtifactStore)
- Output contract specification (must match required_outputs)
- Exit criteria (self-check list)

### Acceptance Criteria
- [ ] Gemini CLI invoked as child_process.spawn subprocess
- [ ] stdout/stderr streamed to trace log file
- [ ] Policy engine validates ALL written files after run
- [ ] Any denied-path write causes run failure with clear error
- [ ] Token count extracted from Gemini CLI output (if available)
- [ ] Timeout respected (from \`agentRun.limits.timeout_ms\`)"

gh issue create \
  --repo "$REPO" \
  --title "[#4.2] agent-adapters: claude-code-adapter.ts (stub)" \
  --label "day-4:agents,type:feature,agent:claude" \
  --body "## Task: Claude Code Adapter (Stub)

**File**: \`packages/agent-adapters/src/claude-code-adapter.ts\`
**Implements**: AgentAdapter interface (same as gemini-adapter)

### Purpose
Stub that returns mock fixture. Will be replaced with real Claude Code CLI integration in a future sprint.

### Acceptance Criteria
- [ ] Implements \`AgentAdapter\` interface
- [ ] Logs \`[STUB] claude-code-adapter: using mock fixture\` warning
- [ ] Returns valid \`AgentRunResult\` from mock fixture file
- [ ] \`pnpm typecheck\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#4.3] agent-adapters: codex-adapter.ts (stub)" \
  --label "day-4:agents,type:feature,agent:codex" \
  --body "## Task: Codex CLI Adapter (Stub)

**File**: \`packages/agent-adapters/src/codex-adapter.ts\`
**Implements**: AgentAdapter interface

### Purpose
Stub for Codex CLI. Same pattern as claude-code-adapter stub.

### Acceptance Criteria
- [ ] Implements \`AgentAdapter\` interface
- [ ] Logs \`[STUB] codex-adapter: using mock fixture\` warning
- [ ] Returns valid \`AgentRunResult\` from mock fixture
- [ ] \`pnpm typecheck\` passes"

# ── Day 5: CanvasX Runtime ────────────────────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 5: CanvasX Runtime Vertical Slice" \
  --label "day-5:canvasx,type:feature" \
  --body "## Epic: CanvasX Runtime Vertical Slice

CanvasX commands are the ONLY interface between AI agents and canvas state.
This epic builds the command runtime and Fabric.js web adapter.

### Key Architecture Principle
CanvasX is adapter-independent. Fabric.js is just ONE rendering adapter.
The CanvasCommand schema is the stable contract. Fabric.js can be swapped
for any other renderer without changing the command interface.

### Child issues: #5.1, #5.2, #5.3, #5.4

### Definition of Done
- \`createFrame\` / \`createSticky\` / \`connect\` execute correctly against CanvasState
- Fabric.js adapter renders all 3 command types in browser
- Invalid commands rejected by validator before execution
- Demo canvas shows 5+ frames and 20+ sticky notes"

gh issue create \
  --repo "$REPO" \
  --title "[#5.1] canvasx-runtime: command types and CanvasState model" \
  --label "day-5:canvasx,type:contract,agent:internal" \
  --body "## Task: CanvasX Runtime — Core Types

**Files**:
- \`packages/canvasx-runtime/src/commands/index.ts\`
- \`packages/canvasx-runtime/src/types.ts\`
**Implements**: #29

### CanvasCommand Types (v1)
\`\`\`typescript
type CanvasCommand =
  | { id: string; type: 'createFrame'; args: { frameId, title, x, y, width, height } }
  | { id: string; type: 'createSticky'; args: { stickyId, frameId, text, x, y, color? } }
  | { id: string; type: 'connect'; args: { fromId, toId, relation: 'depends_on'|'inspires'|'belongs_to' } }
  | { id: string; type: 'setLabel'; args: { objectId, label } }
  | { id: string; type: 'deleteObject'; args: { objectId, reason } }

type CanvasObject = { id: string; type: string; x: number; y: number; width?: number; height?: number; payload: Record<string, unknown> }
type CanvasState = { boardId: string; revision: number; objects: Map<string, CanvasObject> }
\`\`\`

### Acceptance Criteria
- [ ] Discriminated union on \`type\` field (no \`any\`)
- [ ] Types match \`packages/contracts/src/canvas-command.schema.ts\` exactly
- [ ] \`CanvasState\` uses \`Map<string, CanvasObject>\` for O(1) lookup by id
- [ ] \`pnpm typecheck\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#5.2] canvasx-runtime: executor.ts — execute commands against CanvasState" \
  --label "day-5:canvasx,type:feature,agent:internal" \
  --body "## Task: CanvasX Command Executor

**File**: \`packages/canvasx-runtime/src/executor.ts\`
**Depends on**: #5.1

### Interface
\`\`\`typescript
function executeCommand(state: CanvasState, command: CanvasCommand): CommandResult
function executeCommandBatch(state: CanvasState, commands: CanvasCommand[]): BatchResult

type CommandResult = { accepted: boolean; newState: CanvasState; error?: string }
type BatchResult = { accepted: number; failed: number; results: CommandResult[]; finalState: CanvasState }
\`\`\`

### Business Rules
| Command | Rules |
|---------|-------|
| createFrame | frameId unique, x/y/width/height positive numbers |
| createSticky | frameId must exist in state, stickyId unique |
| connect | both fromId and toId must exist in state |
| setLabel | objectId must exist |
| deleteObject | objectId must exist, reason non-empty |

### Acceptance Criteria
- [ ] All 5 command types implemented (returns error, never throws)
- [ ] Revision incremented by 1 on each accepted command
- [ ] \`executeCommandBatch\` is atomic: all or nothing on error
- [ ] Unit tests: all command types + all error cases
- [ ] \`pnpm test\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#5.3] canvasx-runtime: validator.ts — schema + semantic validation" \
  --label "day-5:canvasx,type:feature,agent:gemini" \
  --body "## Task: CanvasX Command Validator

**File**: \`packages/canvasx-runtime/src/validator.ts\`
**Agent**: Gemini (test agent writes tests)
**Depends on**: #5.1

### Two-pass Validation
1. **Schema pass**: Each command validates against Zod schema (from contracts)
2. **Semantic pass**: Cross-command consistency checks

### Semantic Checks
- \`createSticky\` references a \`frameId\` that exists in state OR in a preceding \`createFrame\` in same batch
- \`connect\` references IDs that exist in state OR created earlier in same batch
- No duplicate \`id\` values within a batch
- No duplicate object IDs (frameId, stickyId) within a batch

### Output
\`\`\`typescript
type ValidationResult = {
  valid: boolean;
  errors: Array<{ commandIndex: number; commandId: string; error: string }>;
}
\`\`\`

### Acceptance Criteria
- [ ] Returns structured errors per-command (not a single error string)
- [ ] Semantic cross-command checks pass correctly
- [ ] Gemini test agent writes tests for: valid batch, schema error, semantic error
- [ ] \`pnpm test\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#5.4] fabric-web-adapter: render-command.ts — Fabric.js canvas renderer" \
  --label "day-5:canvasx,type:feature,agent:codex" \
  --body "## Task: Fabric.js Web Adapter

**File**: \`packages/fabric-web-adapter/src/render-command.ts\`
**Agent**: Codex (frontend)
**Deps**: \`fabric\` (v6)
**Depends on**: #5.1

### Core Principle
Fabric.js is a RENDERING ADAPTER only. It must not leak into CanvasX runtime types.
All Fabric.js types are confined to this package.

### Implementation
\`\`\`typescript
function renderCommandBatch(
  canvas: fabric.Canvas,
  commands: CanvasCommand[],
  state: CanvasState
): RenderResult

// Command → Fabric.js mapping:
// createFrame  → fabric.Rect (rounded corners) + fabric.Text (title)
// createSticky → fabric.Group (colored rect + text, slight shadow)
// connect      → fabric.Line/Path with arrowhead
\`\`\`

### Visual Style
\`\`\`
Frame:    rounded corners (r=8), border: rgba(255,255,255,0.15), fill: rgba(255,255,255,0.04)
Sticky:   fill: #FCD34D (yellow) or passed color, shadow, 240x180px default
Connector: stroke: rgba(255,255,255,0.4), arrowhead at target end
\`\`\`

### Acceptance Criteria
- [ ] All 3 primary command types render visually on canvas
- [ ] Objects positioned at correct (x, y) from command args
- [ ] Frame title displayed inside frame at top-left
- [ ] Sticky text wraps within bounds
- [ ] Connector has visible arrowhead at target end
- [ ] No Fabric.js types exported from this package's public API"

# ── Day 6: Graph Runtime + Workshop Preview ───────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 6: Graph Runtime + Workshop Preview" \
  --label "day-6:graph-collab,type:feature" \
  --body "## Epic: Graph Runtime + Workshop Preview

Graph runtime drives the React Flow visualization of the agent workflow DAG.
Workshop Preview shows the generated canvas output (single-user, no real-time sync).

> ⚠️ Scope decision: multi-user collaboration (Yjs/Redis awareness) is OUT of v1 demo.
> Goal is a simpler, more reliable single-user demo that still demonstrates the full architecture.

### Child issues: #6.1, #6.2, #6.3, #6.4

### Definition of Done
- Graph runtime generates task graph with 5+ phases and correct edges
- React Flow adapter renders all node types with distinct visual styles
- Workshop Preview page shows canvas output from CanvasX commands
- User can enter a workshop goal and see frames + sticky notes rendered in < 3 seconds"

gh issue create \
  --repo "$REPO" \
  --title "[#6.1] graph-runtime: graph.ts — GraphNode and GraphEdge types" \
  --label "day-6:graph-collab,type:contract,agent:internal" \
  --body "## Task: Graph Runtime Types

**File**: \`packages/graph-runtime/src/graph.ts\`
**Depends on**: #7 (graph.schema.ts from contracts)

### Types
\`\`\`typescript
type NodeType = 'task' | 'phase' | 'agent' | 'human-approval' | 'gate';
type NodeStatus = 'pending' | 'running' | 'completed' | 'failed' | 'skipped';
type EdgeType = 'sequence' | 'dependency' | 'data-flow';

type GraphNode = { id, type: NodeType, label, description?, position: {x,y}, data: Record<string,unknown>, status: NodeStatus }
type GraphEdge = { id, source, target, type: EdgeType, label?, animated: boolean }
type Graph = { nodes: GraphNode[]; edges: GraphEdge[] }
\`\`\`

### Helper functions
\`\`\`typescript
function buildGraph(nodes: GraphNode[], edges: GraphEdge[]): Graph
function addNode(graph: Graph, node: GraphNode): Graph
function addEdge(graph: Graph, edge: GraphEdge): Graph
function removeNode(graph: Graph, nodeId: string): Graph  // also removes connected edges
function updateNodeStatus(graph: Graph, nodeId: string, status: NodeStatus): Graph
\`\`\`

### Acceptance Criteria
- [ ] Types exactly match \`packages/contracts/src/graph.schema.ts\`
- [ ] All helper functions are pure (return new Graph, no mutation)
- [ ] \`removeNode\` also removes all edges connected to that node
- [ ] \`pnpm typecheck\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#6.2] graph-runtime: planner.ts — generate Design Sprint task graph" \
  --label "day-6:graph-collab,type:feature,agent:gemini" \
  --body "## Task: Graph Planner for Design Sprint

**File**: \`packages/graph-runtime/src/planner.ts\`
**Agent**: Gemini
**Depends on**: #6.1

### Purpose
Generate the Design Sprint Workshop task graph as a static fixture.
The Task Planner Agent will call this for the demo.

### Implementation
\`\`\`typescript
function planDesignSprintGraph(requirements: FunctionalRequirement[]): Graph
\`\`\`

### Expected Output (Design Sprint Workshop Agent)
Nodes:
- Phase nodes: Understand, Define, Ideate, Prototype, Test (5 phases)
- Task nodes: one per FR (FR-001 through FR-004)
- Agent nodes: codex-frontend, gemini-test, claude-review
- Gate nodes: architect-approval, review-approval, final-approval

Edges:
- Understand → Define → Ideate → Prototype → Test (sequence)
- Each FR task → corresponding agent (data-flow)
- Each agent → review gate (dependency)
- Review gate → final-approval gate (sequence)

### Acceptance Criteria
- [ ] Returns valid Graph (validates against GraphSchema from contracts)
- [ ] Exactly 5 phase nodes
- [ ] At least 4 task nodes (one per FR)
- [ ] At least 3 gate nodes
- [ ] Edges represent real dependencies (no orphan nodes)
- [ ] Gemini agent writes tests verifying node/edge counts"

gh issue create \
  --repo "$REPO" \
  --title "[#6.3] reactflow-web-adapter: graph-to-reactflow.ts" \
  --label "day-6:graph-collab,type:feature,agent:codex" \
  --body "## Task: React Flow Adapter

**File**: \`packages/reactflow-web-adapter/src/graph-to-reactflow.ts\`
**Agent**: Codex (frontend)
**Deps**: \`reactflow\`, \`@dagrejs/dagre\`
**Depends on**: #6.1

### Purpose
Convert Graph runtime data to React Flow nodes/edges.
React Flow is a rendering adapter; Graph runtime is the source of truth.

### Implementation
\`\`\`typescript
function graphToReactFlow(graph: Graph): { nodes: ReactFlowNode[]; edges: ReactFlowEdge[] }
function applyDagreLayout(nodes: ReactFlowNode[], edges: ReactFlowEdge[]): { nodes, edges }
\`\`\`

### Node Visual Mapping
| type | shape | color |
|------|-------|-------|
| task | rounded rect | blue (#3B82F6) |
| phase | large rect | purple (#8B5CF6) |
| agent (codex) | circle | amber (#F59E0B) |
| agent (gemini) | circle | green (#10B981) |
| agent (claude) | circle | sky (#0EA5E9) |
| gate | diamond | amber (#F59E0B) |
| human-approval | hexagon | red (#EF4444) |

### Status → Visual
| status | style |
|--------|-------|
| pending | opacity: 0.5, gray border |
| running | animated border, pulse shadow |
| completed | solid green border |
| failed | solid red border |
| skipped | strikethrough label |

### Acceptance Criteria
- [ ] All 5 node types have distinct visual styles (custom React Flow node components)
- [ ] dagre auto-layout applied (LR direction)
- [ ] Running nodes have CSS keyframe pulse animation
- [ ] \`pnpm typecheck\` passes"

gh issue create \
  --repo "$REPO" \
  --title "[#6.4] web: WorkshopPreview page — single-user canvas output display" \
  --label "day-6:graph-collab,type:feature,agent:codex" \
  --body "## Task: Workshop Preview Page

**File**: \`apps/web/app/preview/[runId]/page.tsx\`
**Agent**: Codex (frontend)
**Depends on**: #5.4 (fabric-web-adapter), #6.3 (reactflow adapter)

### Purpose
Show the generated Workshop Agent output in a single-user canvas view.
This is the demo's money shot: user sees AI-generated board content.

### Layout
\`\`\`
┌─────────────────────────────────────────────────────────┐
│  🎯 Workshop Preview: Design Sprint                      │
│  Run: run-workshop-001 · Generated: 12:45:03             │
├──────────────────────────────────────────────────────────┤
│  [Enter workshop goal:                        ] [Generate]│
├──────────────────────────────────────────────────────────┤
│                                                          │
│  ┌── Understand ──┐  ┌── Define ──┐  ┌── Ideate ──┐    │
│  │ 📝 User needs  │  │ 📝 HMW?    │  │ 💡 Ideas   │   │
│  │ 📝 Research    │  │ 📝 Goals   │  │ 💡 Concepts│   │
│  └────────────────┘  └────────────┘  └────────────┘    │
│                                                          │
│  Generated: 5 frames · 22 stickies · 3 connectors   ✓  │
└──────────────────────────────────────────────────────────┘
\`\`\`

### Behavior
1. Load \`release_package.json\` for the runId
2. Extract \`canvas_commands\` from \`generated_capabilities\`
3. Execute CanvasX commands through Fabric.js adapter (read-only canvas)
4. Display stats bar: frame count, sticky count, connector count
5. Workshop Goal input: POST /api/workshop/generate → re-render

### Acceptance Criteria
- [ ] Fabric.js canvas renders all createFrame, createSticky, connect commands
- [ ] Stats bar shows correct counts from CanvasState after execution
- [ ] At least 5 frames and 20 stickies from the example fixture
- [ ] Goal input triggers new harness run and canvas re-renders
- [ ] NO Yjs, WebSocket, or collaboration dependencies
- [ ] Loading spinner while canvas commands execute"

# ── Day 7: Verification + Release + Infra ────────────────────────────────────

gh issue create \
  --repo "$REPO" \
  --title "[EPIC] Day 7: Verification + Release Package + Infra" \
  --label "day-7:verification,type:feature" \
  --body "## Epic: Verification + Release Package + Infra

Final layer: automated verification, release package generation,
Temporal workflow, simplified infra (no Redis/Yjs), and demo replay script.

### Child issues: #7.1 through #7.8

### Infra (simplified from original plan)
- PostgreSQL + AGE + pgvector
- MinIO (S3-compatible)
- Temporal + Temporal UI
- ❌ Redis removed (no collaboration)
- ❌ Yjs server removed (no real-time sync)

### Definition of Done
- \`pnpm test && pnpm typecheck && pnpm lint\` all pass
- Release package includes all required artifacts with hashes
- Temporal workflow runs requirement→release flow and recovers from crash
- docker-compose starts 4 services (postgres, minio, temporal, temporal-ui)
- Demo replay script completes in < 5 minutes"

gh issue create \
  --repo "$REPO" \
  --title "[#7.1] evals: acceptance-eval.ts — verify against success_criteria" \
  --label "day-7:verification,type:feature,agent:gemini" \
  --body "## Task: Acceptance Evaluator

**File**: \`packages/evals/src/acceptance-eval.ts\`
**Agent**: Gemini (test agent)

### Purpose
Run each \`SuccessCriterion\` from \`RequirementPackage\` against the generated artifacts.
This is the automated gate that gates 'passed' status on the ReleasePackage.

### Implementation
\`\`\`typescript
async function runAcceptanceEval(
  requirement: RequirementPackage,
  releasePackage: ReleasePackage,
  workdir: string
): Promise<EvalReport>

type EvalReport = {
  requirement_id: string;
  passed: boolean;
  score: number; // 0-100, (passed/total) * 100
  criteria_results: Array<{
    criterion_id: string;
    passed: boolean;
    output?: string;
    error?: string;
  }>;
  timestamp: string;
}
\`\`\`

### Criterion Execution
| criterion.automated | criterion.command | Execution |
|---------------------|-------------------|-----------|
| true | set | shell exec, check exit code 0 |
| true | not set | skip (warn) |
| false | — | manual gate (require human approval) |

### Acceptance Criteria
- [ ] All automated criteria executed as shell commands in workdir
- [ ] \`score = (passed / total) * 100\` (integer)
- [ ] EvalReport written to ArtifactStore with content hash
- [ ] Failure details include full stdout/stderr (truncated to 4KB)
- [ ] Non-automated criteria flagged as manual_required in output"

gh issue create \
  --repo "$REPO" \
  --title "[#7.2] workflows: Temporal requirement-to-release workflow" \
  --label "day-7:verification,type:feature,agent:internal" \
  --body "## Task: Temporal Durable Workflow

**Files**:
- \`packages/workflows/temporal/src/requirement-to-release.workflow.ts\`
- \`packages/workflows/temporal/src/activities.ts\`
**Deps**: \`@temporalio/workflow\`, \`@temporalio/activity\`, \`@temporalio/worker\`

### Purpose
Wrap the Harness orchestrator in Temporal for crash recovery + checkpoint.
If the process dies mid-workflow, Temporal replays from the last activity checkpoint.

### Workflow
\`\`\`typescript
export async function requirementToReleaseWorkflow(
  input: HarnessInput
): Promise<ReleasePackage>
\`\`\`

### Activities (one per workflow step)
\`\`\`
normalizeRequirement    → step 0-1
generateProductSpec     → step 2
generateArchitecture    → step 3
planTasks               → step 4
buildContext            → step 5
assignAgents            → step 6
runParallelAgents       → step 7 (uses Promise.all inside activity)
reviewPatches           → step 8
integratePatches        → step 9
runVerification         → step 10
repairLoop              → step 11
buildReleasePackage     → step 12
persistTrace            → step 13
\`\`\`

### Gate Activities (HITL)
Gates use Temporal signals: human sends \`approve\` or \`reject\` signal.
Workflow uses \`condition()\` to wait for signal with timeout.

### Acceptance Criteria
- [ ] Workflow registered with Temporal worker
- [ ] Each activity has retry policy (maxAttempts: 3, backoff: exponential)
- [ ] Gate activities use \`setHandler\` + \`condition()\` for HITL
- [ ] Workflow ID: \`harness-\${requirement.id}\`
- [ ] Worker starts with \`pnpm temporal:worker\`"

gh issue create \
  --repo "$REPO" \
  --title "[#7.3] infra: docker-compose.yml — PostgreSQL, MinIO, Temporal" \
  --label "day-7:verification,type:infra,agent:internal" \
  --body "## Task: Docker Compose Infrastructure

**File**: \`infra/docker-compose.yml\`

> ℹ️ Simplified scope: Redis and Yjs server removed (no collaboration in v1 demo).

### Services (4 total)
\`\`\`yaml
services:
  postgres:
    image: apache/age:latest
    ports: ['5432:5432']
    environment:
      POSTGRES_DB: harnessdemo
      POSTGRES_USER: harness
      POSTGRES_PASSWORD: harness_dev
    volumes:
      - ./postgres/init.sql:/docker-entrypoint-initdb.d/init.sql
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ['CMD-SHELL', 'pg_isready -U harness -d harnessdemo']
      interval: 5s
      timeout: 5s
      retries: 10

  minio:
    image: minio/minio:latest
    ports: ['9000:9000', '9001:9001']
    environment:
      MINIO_ROOT_USER: minioadmin
      MINIO_ROOT_PASSWORD: minioadmin
    command: server /data --console-address ':9001'
    volumes:
      - minio_data:/data

  temporal:
    image: temporalio/auto-setup:1.24
    ports: ['7233:7233']
    environment:
      DB: postgresql
      DB_PORT: 5432
      POSTGRES_USER: harness
      POSTGRES_PWD: harness_dev
      POSTGRES_SEEDS: postgres
    depends_on:
      postgres:
        condition: service_healthy

  temporal-ui:
    image: temporalio/ui:2.28
    ports: ['8080:8080']
    environment:
      TEMPORAL_ADDRESS: temporal:7233
    depends_on:
      - temporal
\`\`\`

### Acceptance Criteria
- [ ] \`docker compose up -d\` starts all 4 services without errors
- [ ] PostgreSQL health check passes
- [ ] Temporal UI at http://localhost:8080 shows empty workflow list
- [ ] MinIO console at http://localhost:9001 accessible
- [ ] \`docker compose down -v\` cleans up all data"

gh issue create \
  --repo "$REPO" \
  --title "[#7.4] infra: postgres/init.sql — AGE + pgvector schema init" \
  --label "day-7:verification,type:infra,agent:internal" \
  --body "## Task: PostgreSQL Initialization Script

**File**: \`infra/postgres/init.sql\`

### Content
\`\`\`sql
-- Extensions
CREATE EXTENSION IF NOT EXISTS age;
LOAD 'age';
SET search_path = ag_catalog, '\$user', public;
CREATE EXTENSION IF NOT EXISTS vector;

-- Harness operational tables
CREATE TABLE IF NOT EXISTS requirement_packages (
  id TEXT PRIMARY KEY,
  content_hash TEXT NOT NULL,
  data JSONB NOT NULL,
  status TEXT DEFAULT 'pending',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS workflow_runs (
  id TEXT PRIMARY KEY,
  requirement_id TEXT REFERENCES requirement_packages(id),
  temporal_run_id TEXT,
  status TEXT DEFAULT 'running',
  started_at TIMESTAMPTZ DEFAULT NOW(),
  completed_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS artifacts (
  id TEXT PRIMARY KEY,
  workflow_run_id TEXT REFERENCES workflow_runs(id),
  type TEXT NOT NULL,
  producer_agent TEXT NOT NULL,
  content_hash TEXT NOT NULL,
  file_path TEXT,
  validation_passed BOOLEAN,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS human_approvals (
  id TEXT PRIMARY KEY,
  workflow_run_id TEXT REFERENCES workflow_runs(id),
  gate_type TEXT NOT NULL,
  decision TEXT NOT NULL,  -- 'approved' | 'rejected'
  approved_by TEXT NOT NULL,
  comment TEXT,
  timestamp TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS release_packages (
  id TEXT PRIMARY KEY,
  requirement_id TEXT REFERENCES requirement_packages(id),
  workflow_run_id TEXT REFERENCES workflow_runs(id),
  status TEXT NOT NULL,
  output_hash TEXT NOT NULL,
  data JSONB NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- AGE graph for ontology
SELECT create_graph('boardx_harness');

-- pgvector for semantic search (workshop templates)
CREATE TABLE IF NOT EXISTS embeddings (
  id TEXT PRIMARY KEY,
  source_type TEXT,  -- 'workshop_template' | 'requirement' | 'architecture'
  content TEXT NOT NULL,
  embedding vector(1536),
  metadata JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS embeddings_vector_idx
  ON embeddings USING ivfflat (embedding vector_cosine_ops)
  WITH (lists = 50);
\`\`\`

### Acceptance Criteria
- [ ] Script runs without errors on \`apache/age:latest\`
- [ ] All 5 tables created
- [ ] AGE graph \`boardx_harness\` created
- [ ] pgvector index created
- [ ] Script is idempotent (uses IF NOT EXISTS everywhere)"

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

### Required Structure for Each Prompt
\`\`\`markdown
# <AgentName> — System Prompt

## Role
One paragraph: who this agent is, what it owns, what it does NOT own.

## Input Artifacts
Bullet list of artifact IDs/types this agent reads.

## Output Contract
Exact schema the output must conform to (with TypeScript type or JSON example).

## Allowed File Paths
List of glob patterns (reminder only — policy engine is the hard constraint).

## Constraints (MUST NOT)
Explicit list of what this agent is forbidden to do.

## Exit Criteria (Self-Check)
Checklist the agent runs before submitting output.
\`\`\`

### Key constraint to include in EVERY prompt
\`\`\`
You are a worker in the BoardX Agent Harness. You do NOT decide the workflow.
You do NOT communicate with other agents. You ONLY:
1. Read your input artifacts
2. Produce your required output artifacts
3. Pass your self-check before submitting
The Harness orchestrator controls all sequencing and routing.
\`\`\`

### Acceptance Criteria
- [ ] All 5 prompts follow required structure
- [ ] Each references its specific output schema (Zod type or JSON example)
- [ ] Constraints section is explicit (not vague)
- [ ] Canvas agent prompt includes full CanvasCommand schema inline
- [ ] Review agent prompt explicitly states it is READ-ONLY (no writes)"

gh issue create \
  --repo "$REPO" \
  --title "[#7.6] demo: requirement-package.example.yaml — full validated example" \
  --label "day-7:verification,type:contract,gate:human-approval" \
  --body "## Task: Demo RequirementPackage YAML

**File**: \`demo/requirement-package.example.yaml\`
**Gate**: Product Owner approval required

### Content
Complete RequirementPackage for the Design Sprint Workshop Agent demo.

Must satisfy:
- id: \`req-workshop-agent-v1\`
- 4 FRs (FR-001 through FR-004)
- Each FR has ≥1 Given/When/Then acceptance criterion
- target_stack aligned with architecture plan
- success_criteria with automated commands where possible

### FR structure required:
| FR | Statement | Key acceptance criterion |
|----|-----------|--------------------------|
| FR-001 | User can enter a workshop goal | Given valid goal → system creates plan |
| FR-002 | System generates CanvasX commands | Commands validate against schema; render via Fabric.js |
| FR-003 | System generates task graph | Graph has ≥5 nodes, valid edges |
| FR-004 | Preview shows generated board | Canvas shows ≥5 frames, ≥20 stickies |

### Acceptance Criteria
- [ ] File validates against RequirementPackageSchema (run: \`pnpm validate:requirement demo/requirement-package.example.yaml\`)
- [ ] content_hash computed and stored in the file
- [ ] All 4 FRs present with complete acceptance criteria
- [ ] success_criteria include at minimum: pnpm test, pnpm typecheck, pnpm lint, frame/sticky count assertions"

gh issue create \
  --repo "$REPO" \
  --title "[#7.7] e2e: playwright tests — full harness demo flow" \
  --label "day-7:verification,type:feature,agent:gemini" \
  --body "## Task: Playwright E2E Tests

**Files**: \`apps/web/tests/e2e/\`
**Agent**: Gemini (test agent)
**Deps**: \`@playwright/test\`

### Test Scenarios (5 required)

**Scenario 1: Requirement Compilation**
\`\`\`
Given: Dashboard is open
When: User enters 'Create a Design Sprint Workshop Agent' in textarea
And: Clicks 'Compile Requirement'
Then: RequirementPackage card shows ID, hash, and FR count
\`\`\`

**Scenario 2: Gate Approval Flow**
\`\`\`
Given: Workflow is running
When: Architect gate opens (ApprovalModal appears)
And: Reviewer clicks 'Approve'
Then: Workflow continues, gate node turns green in Workflow Graph
\`\`\`

**Scenario 3: Canvas Rendering**
\`\`\`
Given: Release package exists with canvas_commands
When: Preview page loads for run ID
Then: Fabric.js canvas shows ≥5 frame objects
And: Canvas shows ≥20 sticky note objects
\`\`\`

**Scenario 4: Workflow Graph Status**
\`\`\`
Given: Workflow is running
Then: All 13 workflow nodes visible in React Flow graph
And: Running nodes have 'pulse' CSS class
And: Completed nodes have green border color
\`\`\`

**Scenario 5: Trace Viewer**
\`\`\`
Given: Release package is complete
When: User opens Trace Viewer
Then: All agent run entries listed in chronological order
And: Clicking an entry shows artifact content
\`\`\`

### Acceptance Criteria
- [ ] All 5 scenarios implemented with \`@playwright/test\`
- [ ] TypeScript strict mode (\`pnpm typecheck\` passes)
- [ ] \`pnpm playwright test\` runs headless
- [ ] Screenshot saved on failure
- [ ] Tests pass in CI (\`CI=true\` env flag)"

gh issue create \
  --repo "$REPO" \
  --title "[#7.8] readme: README.md + .agents/AGENTS.md for harnessdemo" \
  --label "day-7:verification,type:infra,agent:internal" \
  --body "## Task: README + AGENTS.md

### README.md
**Section structure**:
1. **What is this?** — one paragraph, Contract-First Agentic Software Engineering
2. **Architecture** — 7-layer mermaid diagram
3. **Quick Start** — docker-compose up + pnpm install + pnpm dev (3 commands max)
4. **The 13-step Workflow** — table with step, name, gate
5. **Agent Boundary Rules** — table of agent → allowed paths → denied paths
6. **Replay Mode vs Fresh Agent Mode** — two-column comparison
7. **Running Tests** — pnpm test, pnpm typecheck, pnpm playwright test

### .agents/AGENTS.md
Rules for any AI agent (Codex, Claude, Gemini, Antigravity) working in this repo.
Model after \`Boardx-next/.agents/AGENTS.md\` structure with harnessdemo-specific rules:
- File scope rules per agent type
- Required artifacts before implementation starts
- Validation commands to run before handoff
- Stop conditions

### Acceptance Criteria
- [ ] README < 500 lines (scannable in 5 minutes)
- [ ] Mermaid diagram renders correctly in GitHub
- [ ] Quick Start works on a fresh \`git clone\` + \`docker compose up\`
- [ ] AGENTS.md has explicit file scope rules for each agent type
- [ ] Both files committed and pushed to main"

echo ""
echo "✅ All remaining GitHub issues created!"
echo "📋 View at: https://github.com/usamshen/harnessdemo/issues"
