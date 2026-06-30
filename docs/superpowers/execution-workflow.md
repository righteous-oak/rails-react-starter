# Execution & Review Workflow

How every implementation plan in this repo gets executed. It composes the
`superpowers:subagent-driven-development` skill (the per-task engine) and extends it with a
two-round adversarial red-team, an independent validation gate, and a drift-surfacing
convention.

**Granularity: one TASK = one branch = one PR.** Each task in a plan runs the full pipeline
below and ends in its own PR against `main` for human review. Tasks are executed
**sequentially with a review gate**: a task's PR is built on already-reviewed code, and the
next task does not start until the human merges the current one.

## Roles (all are fresh subagents unless noted)

| Role | Job | Model floor |
|---|---|---|
| **Controller** (main loop, not a subagent) | Orchestrates; adjudicates findings; opens PRs; never edits code directly | session model |
| **Implementer** | TDD one task; atomic commits; updates `TECH_STACK.md` if it introduces a tool | cheap when the task brief contains full code; standard for integration tasks |
| **Task reviewer** | Spec compliance + code quality gate | standard, scaled to diff |
| **Red Team A** | Whole-task-diff adversarial review, round 1 (incl. architecture) | most capable |
| **Red Team B** | Whole-task-diff adversarial review, round 2 — a *different* subagent, blind to A | most capable |
| **Validator** | Independent validation: gates + the task's stated deliverable | standard/most capable |

Always specify the model explicitly on every dispatch. Hand inputs/outputs as **files**
(briefs, reports, diff packages) so bulk text never lodges in the controller's context.

## Tracking (GitHub Project)

The detailed specs and plans stay in `docs/superpowers/` (source of truth). A **GitHub
Project** board is the status/visibility layer on top — it does **not** duplicate the plan
detail.

- **Project:** "rails-react-starter — build" — user Project #3
  (https://github.com/users/righteous-oak/projects/3).
- **One issue per task**, titled `Plan N · Task M: <title>`, assigned to the plan's
  **milestone** (`Plan N: …`), linking to the plan section (not copying it).
- **Status columns:** `Todo` → `In Progress` → `Done`. Set a task `In Progress` when its branch
  is cut; the per-task PR body includes **`Closes #<issue>`**, so merging closes the issue and
  moves it to `Done`.
- The board — not the ledger — is the human-facing status. `.superpowers/sdd/progress.md`
  remains only crash-recovery scratch for the controller.

## Phase setup (once per plan)

- Read the plan once. Run the `subagent-driven-development` **pre-flight plan review**: scan
  for tasks that contradict each other or the Global Constraints, and batch any conflicts to
  the human before starting.
- Ensure `main` is pushed to `origin` (PR base).
- Ensure the plan's tasks exist as issues on the **Project board** (one per task, under the
  plan's milestone). Create them if a new plan was just authored.
- Keep the `.superpowers/sdd/progress.md` ledger as crash-recovery scratch (survives
  compaction); the board is the status source of truth.
- Create one todo per task.

## Per-task pipeline

For each task **N**, in plan order:

```
0  Track         set the task's Project issue to In Progress
1  Branch        git fetch origin; branch task-N-<slug> off origin/main
2  Implement     fresh implementer: TDD, atomic commits, TECH_STACK upkeep  → specs pass
3  Task review   spec compliance + code quality; fix loop until both pass
4  Red Team A    whole-task-diff adversarial review (round 1, incl. architecture)
5  Adjudicate A  evaluate, push back, apply warranted fixes
6  Red Team B    separate subagent, blind to A; also checks A's fixes for regressions
7  Adjudicate B  evaluate, push back, apply warranted fixes
8  Validate      independent validator: gates + the task's deliverable → PASS/FAIL
9  PR + alert    push branch; open PR via gh with "Closes #<issue>"; ALERT human; surface drift
10 Gate          STOP. On merge the issue auto-closes → Done; then task N+1 off updated main
```

### 2 — Implement
Dispatch a fresh implementer with the task brief (`scripts/task-brief PLAN_FILE N`), where it
fits (1 line), interfaces/decisions from earlier tasks, and the report-file path. It follows
**TDD**, makes **small atomic commits**, and — if it introduces a new tool — **amends
`TECH_STACK.md` in the same change set**.

### 3 — Task review
Generate the diff package (`scripts/review-package BASE HEAD`, BASE = commit before dispatch)
and dispatch the task reviewer (spec + quality) with brief + report + package + the verbatim
Global Constraints. Resolve any "⚠️ cannot verify from diff" items yourself. Fix Critical/
Important findings via a fix subagent and re-review until both verdicts pass.

### 4 & 6 — Red Team (two independent rounds)
Build the task-diff package and dispatch Red Team A on the most capable model using the
**rubric** below. After adjudicating A and applying fixes, rebuild the package and dispatch a
**separate** subagent, Red Team B, with the same rubric — **blind to A's findings** (the
point is independence) — and also asked whether A's fixes introduced regressions.

### 5 & 7 — Adjudicate
Apply `superpowers:receiving-code-review` discipline: **verify each finding before acting;
push back on the wrong ones; never perform agreement.** For each: confirm against code/spec,
then Fix / Won't-fix (with reason) / Escalate. Dispatch **one** fix subagent with the full
accepted set (not one fixer per finding); the fixer re-runs covering tests and reports command
+ output.

**Architectural findings** — any finding that questions a design choice rather than its
execution — are **never silently auto-fixed**. Surface them to the human with the trade-off.
If the human (or, where the controller is confident, the controller) decides to change
direction and it alters the plan/spec, edit those docs per the **drift convention**.

### 8 — Validate
Dispatch a fresh validator (not any prior implementer/red-teamer). It runs the full gate
(`bash scripts/check.sh` + any frontend equivalents), confirms the task's **stated deliverable**
is met, confirms specs pass where called for, and confirms the OpenAPI contract is committed +
drift-free. Reports PASS/FAIL with evidence. On FAIL, loop to a fix subagent and re-validate.

### 9 & 10 — PR, alert, gate
Push the branch and open a PR via `gh pr create` against `main` (concise conventional title;
body summarizes the task, commits, both red-team rounds, and validation evidence). **Alert the
human**: "Task N complete — PR ready for your review," including any **unstaged** plan/spec
drift. Then **STOP** and wait for the merge — do not start task N+1. (This sequential gate is a
deliberate override of the skill's "don't check in between tasks": the human asked to review
each task's PR.)

## Red-team rubric (steps 4 & 6)

Red-teamers do **more than "is the implementation well done."** Required coverage, each
reported explicitly (state "none found" rather than omitting a category):

1. **Correctness** — logic errors, edge cases, race conditions, error paths.
2. **Security** — authz/authn gaps, injection, CSRF/session handling, data exposure, secrets.
3. **Spec & contract adherence** — matches the design spec and OpenAPI contract? Plain-REST
   shape, RFC 9457 errors, snake_case, Action Policy on every record action.
4. **Tests** — do they assert real behavior? Coverage gaps? Vacuous passes?
5. **Architecture** *(first-class, do not skip)* — **does anything call a design choice into
   question?** Wrong boundaries, a pattern that won't scale to the next phase, a leaky
   abstraction, a simpler structure the code is fighting, a contract decision that will hurt
   the frontend. Flag it even if the code "works."

Findings carry: severity (Critical/Important/Minor), category (incl. `architecture`), exact
`file:line`, the problem, and a suggested direction. The dispatch must **not** pre-judge or
tell the red-teamer what not to flag.

## Cross-cutting rules

- **Commits:** small and atomic — one logical change each. **Conventional Commit** style
  (`feat(backend): …`, `test(web): …`, `fix:`, `docs:`, `ci:`, `refactor:`). Subject
  informative but concise (≤ ~72 chars); body only when it adds real context. End every
  message with: `Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>`
- **TECH_STACK.md:** any change set that introduces a new tool/library amends it in the **same
  commit** (summary line + deep-dive). New tech isn't "introduced" until documented there.
  (These edits **are** committed — they are not drift.)
- **Drift convention:** code, tests, and `TECH_STACK.md` are always committed and pushed to the
  task PR. But if executing a task forced a change to the **implementation plan** or **design
  spec**, edit those two docs and **leave the edits UNSTAGED** in the working tree. At the
  alert (step 9), `git status` / `git diff` then shows exactly how the build diverged from the
  plan — that unstaged diff is the human's drift review, surfaced alongside the PR. (Nothing
  diverged → nothing unstaged → the plan held.)
- **Model selection:** cheapest tier for transcription-heavy tasks (the plan already contains
  the code), standard for integration/judgment, most capable for red-team and validation.
- **Durable progress:** trust the ledger + `git log` over memory after any compaction.

## What the human sees at each gate

> "Task N complete: <commits> commits, 2 red-team rounds + independent validation passed.
> PR #<n> ready for review." — plus, if any, the **unstaged** plan/spec diff showing what
> diverged from the plan. Then I wait for your merge before starting task N+1.
