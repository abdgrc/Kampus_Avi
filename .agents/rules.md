# Campus Quest - Agent Development Rules

## 1. Core Engineering Principles
- **SOLID & Clean Separation:** Domain logic (`lib/domain/`) MUST have zero imports from Flutter UI (`package:flutter/...`) or SQLite (`sqflite`).
- **Contract-First:** Never guess method signatures or schemas. Read existing interfaces before implementing or calling them.
- **Type Safety:** Prevent invalid states in constructors (e.g., reject duplicate task IDs, unknown prerequisites, and cyclic dependencies).
- **Offline-First:** The entire scenario must run without an internet connection.

## 2. Mandatory Assignment Invariants (Acceptance Checks)
Every feature and refactor MUST preserve these 6 rules:
1. **Parallelism:** T2 and T3 can be completed in any order; T4 remains `Locked` until BOTH T2 and T3 are `Completed`.
2. **Validation:** Wrong answers never complete a task (state stays `InProgress`, wrong attempts increment). Invalid/malformed/wrong-scenario QR codes do not alter progress or score.
3. **Hint Penalty Idempotency:** Re-opening an already requested hint must NOT apply the `-10` point penalty again.
4. **Reward Idempotency:** Re-submitting a correct answer or re-scanning a completed task must NOT grant points again.
5. **Persistence:** Restarting the app restores active/completed tasks, wrong attempts, used hints, discovered clues, and scores. Starting a new session resets progress while preserving past sessions as history.
6. **Graph Integrity:** Scenario builder MUST reject duplicate task IDs, missing prerequisite references, and prerequisite cycles.

## 3. Scoring Formula (Individual Project)
- Formula: `TaskScore = max(0, 100 - 10 * H - 5 * W)`
  - `H` = number of distinct hints requested for that task.
  - `W` = number of wrong answer attempts before completion.
- Max score for 5 tasks = `500`. Incomplete tasks contribute `0`.
- Publish completion events (Observer) ONLY after successful persistence to SQLite.

## 4. Workflow & Verification
- Never commit directly to `main`. Work on `chore/...`, `feat/...`, `fix/...`, or `test/...` branches.
- Run `flutter analyze` and `flutter test` after every significant change.
- Write unit tests for all domain rules and GoF patterns before moving to the UI layer.
