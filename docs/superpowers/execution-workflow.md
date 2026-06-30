# Execution & Review Workflow

How every implementation plan in this repo gets executed. It composes the
`superpowers:subagent-driven-development` skill (the per-task engine) and extends it with a
two-round adversarial red-team, an independent validation gate, and a drift-surfacing
convention. Apply it once per **phase** (one plan = one phase = one branch/PR).

## Roles (all are fresh subagents unless noted)

| Role | Job | Model floor |
|---|---|---|
| **Controller** (main loop, not a subagent) | Orchestrates; adjudicates findings; never edits code directly | session model |
| **Implementer** | TDD one task; atomic commits; updates `TECH_STACK.md` if it introduces a tool | cheap when the task brief contains full code; standard for integration tasks |
| **Task reviewer** | Per-task gate: spec compliance + code quality | standard, scaled to diff |
| **Red Team A** | Whole-PR adversarial review, round 1 (incl. architecture) | most capable |
| **Red Team B** | Whole-PR adversarial review, round 2 — a *different* subagent, independent of A | most capable |
| **Validator** | Independent final validation: full suite + gates + per-task deliverable check | standard/most capable |

Always specify the model explicitly on every dispatch. Hand inputs/outputs as **files**
(briefs, reports, diff packages) so bulk text never lodges in the controller's context.

## The pipeline

```
Phase 0  Setup           → branch, ledger, pre-flight plan review, todos
Phase 1  Per-task loop   → implement → specs pass → task review → fix loop → ledger  (repeat)
Phase 2  Red Team A      → whole-PR adversarial review (round 1)
Phase 3  Adjudicate A    → evaluate, push back, apply warranted fixes
Phase 4  Red Team B      → whole-PR adversarial review (round 2, separate subagent)
Phase 5  Adjudicate B    → evaluate, push back, apply warranted fixes
Phase 6  Validation      → independent validator runs every gate + deliverable check
Phase 7  Completion      → if green, alert the human; surface unstaged plan/spec drift
```

### Phase 0 — Setup
- **Never implement on `main`.** Create a phase branch (`plan-N-<slug>`, e.g. `plan-1-foundation`). One branch → one PR per phase (mirrors aroma_forge's phase PRs).
- Read the plan once. Run the `subagent-driven-development` **pre-flight plan review**: scan for tasks that contradict each other or the Global Constraints, and batch any conflicts to the human before starting.
- Start/resume the progress ledger at `.superpowers/sdd/progress.md`. Tasks marked complete there are DONE — never re-dispatch them (survives compaction).
- Create one todo per task.

### Phase 1 — Per-task loop (the subagent-driven engine)
For each task, in order:
1. Extract the task brief to a file (`scripts/task-brief PLAN_FILE N`); dispatch a fresh **implementer** with: where the task fits (1 line), the brief path, interfaces/decisions from earlier tasks, your resolution of any brief ambiguity, and the report-file path.
2. Implementer follows **TDD** (failing test → minimal code → passing), makes **small atomic commits** (see Commit rules), and — if it introduces a new tool — **amends `TECH_STACK.md` in the same change set**.
3. On `DONE`, generate the review package (`scripts/review-package BASE HEAD`, BASE = commit recorded before dispatch) and dispatch the **task reviewer** (spec compliance + code quality) with brief + report + package + the verbatim Global Constraints.
4. Resolve any "⚠️ cannot verify from diff" items yourself. Dispatch a fix subagent for Critical/Important findings; re-review until both verdicts pass. Record Minor findings in the ledger for the red-team to triage.
5. Append `Task N: complete (commits <base7>..<head7>, review clean)` to the ledger. Continue — **do not check in with the human between tasks.**

### Phase 2 — Red Team A (whole-PR, round 1)
After every task is complete and the suite is green, build the branch package
(`scripts/review-package $(git merge-base main HEAD) HEAD`) and dispatch **Red Team A** on
the most capable model, using the **red-team rubric** below. Output is a structured findings
file.

### Phase 3 — Adjudicate Red Team A
Apply `superpowers:receiving-code-review` discipline: **verify each finding before acting; push back on the wrong ones; never perform agreement.**
- For each finding: confirm it against the code/spec, then decide Fix / Won't-fix (with reason) / Escalate.
- Dispatch **one** fix subagent with the full set of accepted Critical/Important findings (not one fixer per finding). Fixes are atomic commits; the fixer re-runs the covering tests and reports command + output.
- **Architectural findings** (a finding that questions a design choice, not just its execution) are never silently "fixed in code": surface them to the human with the trade-off, OR — if the controller is confident — record the decision and, if it changes the plan/spec, edit those docs per the **drift convention** (Phase 7).

### Phase 4 — Red Team B (whole-PR, round 2)
Rebuild the package (it now includes Phase 3 fixes) and dispatch a **separate** subagent,
**Red Team B**, with the same rubric, explicitly also checking **whether Red Team A's fixes
introduced regressions or new issues**. B must not be told what A found — independence is the
point.

### Phase 5 — Adjudicate Red Team B
Same as Phase 3 for B's findings.

### Phase 6 — Independent validation
Dispatch a fresh **Validator** (not any prior implementer/red-teamer). It must:
- Run the full gate: `bash scripts/check.sh` (lint, brakeman, RSpec, OpenAPI drift) and any frontend equivalents.
- Confirm **each task's stated deliverable** in the plan is actually met (walk the plan's task list).
- Confirm specs pass where called for, and the OpenAPI contract is committed and drift-free.
- Report PASS/FAIL with evidence (commands + output). On FAIL, loop back to a fix subagent and re-validate.

### Phase 7 — Completion
- When validation is **PASS**, **alert the human**: "Phase N complete and ready for your review," with a concise summary (tasks, commits, red-team rounds, validation evidence).
- **Do not auto-merge.** `superpowers:finishing-a-development-branch` runs only after the human reviews.

## Red-team rubric (Phases 2 & 4)

Red-teamers do **more than "is the implementation well done."** Required coverage, each
reported explicitly (state "none found" rather than omitting a category):

1. **Correctness** — logic errors, edge cases, race conditions, error paths.
2. **Security** — authz/authn gaps, injection, CSRF/session handling, data exposure, secrets.
3. **Spec & contract adherence** — does it match the design spec and the OpenAPI contract? Plain-REST shape, RFC 9457 errors, snake_case, Action Policy on every record action.
4. **Tests** — do they assert real behavior? Coverage gaps? Tests that pass vacuously?
5. **Architecture** *(first-class, do not skip)* — **does anything call a design choice into question?** Wrong boundaries, a pattern that won't scale to the next phase, an abstraction that leaks, a simpler structure that the code is fighting, a contract decision that will hurt the frontend. Flag it even if the code "works."

Findings carry: severity (Critical/Important/Minor), category (incl. `architecture`), exact
`file:line`, the problem, and a suggested direction. The dispatch must **not** pre-judge or
tell the red-teamer what not to flag.

## Cross-cutting rules

- **Commits:** small and atomic — one logical change each. **Conventional Commit** style
  (`feat(backend): …`, `test(web): …`, `fix: …`, `docs: …`, `ci: …`, `refactor: …`).
  Subject informative but concise (≤ ~72 chars); body only when it adds real context. End
  every message with:
  `Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>`
- **TECH_STACK.md:** any change set that introduces a new tool/library must amend it in the
  **same commit** (summary line + deep-dive section). New tech isn't "introduced" until it's
  documented there. (These edits **are** committed normally — they are not drift.)
- **Drift convention (Phase 7):** code, tests, and `TECH_STACK.md` are always committed. But
  if execution forced a change to the **implementation plan** or the **design spec**, edit
  those two docs and **leave the edits UNSTAGED** in the working tree. At completion,
  `git status` / `git diff` then shows exactly how the build diverged from the original plan
  — that unstaged diff is the human's drift review. (If nothing diverged, there is nothing
  unstaged and the plan held.)
- **Model selection:** cheapest tier for transcription-heavy tasks (the plan already contains
  the code), standard for integration/judgment, most capable for red-team and validation.
- **No mid-phase check-ins.** Execute continuously; stop only on an unresolvable BLOCK, a
  genuine ambiguity, or phase completion.
- **Durable progress:** trust the ledger + `git log` over memory after any compaction.

## One-line summary of what the human sees at the end

> "Phase N complete: <tasks> tasks, <commits> commits, 2 red-team rounds + independent
> validation passed. Ready for review." — plus, if any, the **unstaged** plan/spec diff
> showing what changed from the original plan.
