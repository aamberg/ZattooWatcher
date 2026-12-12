---
name: project-workflow
description: >-
  Manages the phased planning, task execution, git branching, and user review
  workflow for ZattooWatcher using GitHub Milestones and Issues via the `gh` CLI.
  Use this skill whenever starting work on the project, continuing the next task
  or phase, reviewing completed tasks, handling bugfixes, or planning a new
  version iteration.
---

# Project Workflow (GitHub Milestones & Issues via `gh`)

Follow this iterative workflow for all feature, fix, and refactor work in **ZattooWatcher**.
All planning state lives on GitHub so it stays synced across devices without polluting code branches.

## Core Mapping

- `AGENTS.md` — Project architecture, conventions, and build/deploy notes.
- **Active GitHub Milestone** (replaces `Plan.md`) — High-level roadmap for the current version/iteration. Its description holds the **Goal** and numbered **Phases** (`1.`, `2.`, …) with concise heads-up notes.
- **Issues in the Active Milestone** (replaces `Task.md`) — Detailed working chunks for the currently active phase.
- **Closed Milestones** (replaces `archivedPlans/`) — Completed iterations archived automatically on GitHub.

## Status Markers

### Phases (in the Milestone Description)
- `[ ]` — Not started
- `[-]` — Currently working on
- `[x]` — Finished (all tasks in this phase accepted/closed)

### Tasks (GitHub Issues in the Active Milestone)
- **Open (no `status:*` label)** — `[ ]` Not started
- **Open + label `status:in-progress`** — `[-]` Currently working on
- **Open + label `status:in-review`** — `[~]` Finished, waiting for user review
- **Closed** — `[x]` Accepted / finished

> **Label setup:** If `status:in-progress` or `status:in-review` labels do not exist in the repo yet, create them once with `gh label create`:
> - `gh label create "status:in-progress" --color "FBCA04" --description "Task is currently in progress"`
> - `gh label create "status:in-review" --color "0E8A16" --description "Task is finished and awaiting user review"`

## Strict Rules

1. **Never stage or commit changes.** Do not run `git add`, `git commit`, or `git push`. The user handles all staging, committing, and merging.
2. **Always pause for review.** After creating/updating a Milestone's phases, after creating task Issues for a new phase, and after finishing any task, summarize what was done and ask the user for review and confirmation before continuing.
3. **One task at a time.** Do not start the next task Issue until the user has explicitly accepted the current one.
4. **Network & git-lock commands:** `gh` API calls require network access; on Windows, `git checkout` / `git branch` operations that write `.git/index.lock` also fail in the sandbox. Run only those commands with `BypassSandbox: true` (keep read-only `git status` sandboxed).

---

## Startup Checklist & Decision Flow

Whenever you start working:
1. Read `AGENTS.md`.
2. Inspect the active (open) Milestone and its Issues:
   - List open milestones: `gh api repos/{owner}/{repo}/milestones?state=open`
   - List issues in the active milestone: `gh issue list --milestone "<MILESTONE_TITLE>" --state all --json number,title,state,labels`
3. If the user is reporting a **bug**, follow the **Ad-Hoc Bugfix Flow** below. Otherwise, follow the first matching case:

### Case 1: An open Issue has label `status:in-review` (`[~]`)
- Do **not** start a new task or modify code.
- Inform the user which Issue (`#<number>`) is awaiting review and ask whether they accept the changes or want adjustments.

### Case 2: An open Issue has label `status:in-progress` (`[-]`)
- Resume work on that Issue on the **current git branch** (do not create a new branch).
- When finished, swap the label to `status:in-review`:
  `gh issue edit <number> --remove-label "status:in-progress" --add-label "status:in-review"`
- Summarize the changes and ask the user for review.

### Case 3: There is an open Issue with no `status:*` label (`[ ]`)
1. **Git Pre-Flight:**
   - Run `git status --porcelain`.
   - If the working tree has uncommitted or untracked changes (excluding gitignored files), **stop** and ask the user to commit or stash them before creating the next task branch.
   - Once clean, switch to `main` (`git checkout main`) and create a new branch off `main`:
     `git checkout -b <type>/<issue-number>-<short-kebab-description>`
   - Use standard prefixes matching this repo: `feature/`, `fix/`, `refactor/`, `qol/`, `chore/`, `docs/` (e.g., `feature/42-epg-search`).
2. **Mark & Implement:**
   - Add `status:in-progress`: `gh issue edit <number> --add-label "status:in-progress"`
   - Implement only the scope of that Issue.
3. **Request Review:**
   - Swap label to `status:in-review`:
     `gh issue edit <number> --remove-label "status:in-progress" --add-label "status:in-review"`
   - Report what changed, which branch was created, and how to test/verify on a Roku device (if applicable).
   - Ask the user for review and whether to continue.

### Case 4: No open Issues in the active Milestone, but the Milestone description has an open `[ ]` phase
1. Pick the next `[ ]` phase in the Milestone description and update it to `[-]` via `gh api -X PATCH repos/{owner}/{repo}/milestones/<number> -f description=...`.
2. Break that phase down into small, concrete working chunks and create a GitHub Issue for each chunk assigned to the Milestone (`gh issue create --milestone "<MILESTONE_TITLE>" --title "..." --body "..."`).
3. Tell the user which phase was activated, list the created Issues, and ask for review and confirmation before starting the first Issue.

### Case 5: No open Issues and no `[ ]` / `[-]` phases left (or no open Milestone exists)
- Tell the user that all phases and tasks are complete (or no active Milestone exists).
- Ask if they would like to close the finished Milestone (if open) and start a new iteration.
- When closing the active Milestone, update `AGENTS.md` to reflect all changes from that milestone.

---

## Ad-Hoc Bugfix Flow

When the user reports a bug, check the active Milestone's open Issues for `status:in-progress` or `status:in-review`:

1. **No active task (`status:in-progress` or `status:in-review`) exists:**
   - if there is an active Milstone, create a Github Issue in the active Milestone. If no milestome is active, just create a Github Issue.
   - Follow the standard **Git Pre-Flight** (require a clean working tree, switch to `main`, and create a `fix/<short-kebab-description>` branch).
   - Fix the bug without staging or committing changes.
   - Summarize the fix and ask the user for review. Once accepted, confirm completion and wait for the user to commit/merge or tell you to resume the Milestone workflow.
2. **Active task exists and the bug IS related to it:**
   - Fix the bug on the **current task branch** (no new branch, no new Issue).
   - If the Issue was `status:in-review`, keep it `status:in-review` (or move to `status:in-progress` while editing and back to `status:in-review` when done) and ask the user for review.
3. **Active task exists and the bug is UNRELATED to it:**
   - Pause and ask the user whether to add the bug as a new Issue in the active Milestone or switch immediately to a separate `fix/<short-kebab-description>` branch.

---

## Handling User Review Responses

- **User accepts a `status:in-review` Issue:**
  1. Close the Issue and remove `status:in-review`:
     `gh issue edit <number> --remove-label "status:in-review"`
     `gh issue close <number> --comment "Accepted in review."`
  2. Check if any open Issues remain in the active Milestone. If none remain, update the active `[-]` phase in the Milestone description to `[x]`.
  3. If the user also asked to continue, proceed to the next step in the Startup Checklist (remembering to wait if the git working tree is still dirty from the just-accepted task).
- **User requests changes on a `status:in-review` Issue:**
  1. Swap the label back to `status:in-progress`:
     `gh issue edit <number> --remove-label "status:in-review" --add-label "status:in-progress"`
  2. Apply the requested changes on the existing task branch.
  3. Swap back to `status:in-review` and ask for re-review.

---

## Starting a New Iteration (New Milestone)

When the user asks to plan a new release/version or agrees to start a new iteration:
1. If a completed open Milestone exists, close it to archive it:
   `gh api -X PATCH repos/{owner}/{repo}/milestones/<number> -f state=closed`
2. **Interview (`/grill-me` style):** Before creating the Milestone, interview the user one question at a time using `ask_question` (providing a recommended answer for each) until there is a shared understanding of the version's main feature, scope, constraints, edge cases, and phase breakdown. Explore the codebase yourself for any technical questions that can be answered from the code.
3. **Plan (`/plan` style):** Create the new Milestone (`gh api -X POST repos/{owner}/{repo}/milestones -f title="<Version / MainFeatureName>" -f description="..."`) with the Goal and numbered phases (`1.`, `2.`, …), each marked `[ ]`, keeping each phase concise with heads-up context for later detailed task creation.
4. Present the new Milestone and its phases to the user and ask for review before activating Phase 1.
