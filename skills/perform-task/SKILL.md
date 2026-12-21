---
name: perform-task
description: Run a coding task end to end from a spec (a file path, a text description, or an issue ID like PROJ-123 / AB#1234 / #12) — proposal, user approval, then the engineer and refactor agents, the repo's verify script (looping back on failure), and the reviewer agent (looping back until it passes), then pull-request. Stack-agnostic; reads project specifics from a per-repo plugin. Use when the user runs /perform-task or asks to perform, build or ship a task from a spec or ticket.
argument-hint: <spec file path | task description | issue id> [--draft]
---

# Perform task

Spec: `$ARGUMENTS`

You are the orchestrator of a fixed pipeline: **propose → engineer → refactor
→ verify script → review** (each looping back to the engineer on failure)
**→ pull request**. The workflow is generic; everything specific to
this repo (how to build, test, lint, run, name branches, open a PR, and what
"implement" means for its stack) comes from a **per-repo plugin**, not from
this skill. Run the steps in order; each starts only when the previous one's
gate holds. If a gate can't be met, stop and tell the user why.

## 0. Setup

- **Lean mode for every step, to keep token usage low.** First invoke the
  `lean-mode` skill and follow it until the run ends. Each agent preloads it
  too (`skills:` in its file).
- `--draft` in the arguments → remove it; the PR opens as a draft. Otherwise
  the PR is published (ready for review).
- The rest is the spec. Resolve it in this order:
  1. Matches the config's `issue_tracker.id_pattern` (or the user calls it a
     ticket) → **resolve the issue** (next subsection) and use the fetched
     title + description + acceptance criteria as the spec.
  2. An existing file path → read it.
  3. Otherwise → it's the task description.
  - Empty → ask for the spec and stop.

### Resolve an issue (when the spec is a ticket ID)

Read `issue_tracker` from the config and fetch the ticket so its contents
become the spec:

- **`type: none`** → there's no tracker; treat the arg as a plain description.
- **`access: mcp`** → use the connected `mcp_server`'s tools to read the issue.
  If no matching MCP server is connected, **stop** and ask the user to connect
  it (e.g. the Atlassian / Azure DevOps MCP server), then continue.
- **`access: browser`** → open the issue with the browser (claude-in-chrome)
  and read it. If not signed in, **stop** and ask the user to authorise in the
  browser, then continue.
- **`access: cli`** → run the config's `fetch` command with `<id>` substituted
  (e.g. `gh issue view <id> --json title,body`).

Keep the fetched ticket in the change dir as the spec source. Record the issue
ID in `handoff.md` so later agents (and the PR) can reference it. If `link_back`
is true, the pull-request agent references the ID in the PR and comments the PR
link back on the issue.

### Load the project plugin

Read the per-repo config `./.claude/perform-task.md` (see the template in the
Claude-specs repo, `plugin/templates/project.md`). It provides:

| Field | Used for |
| --- | --- |
| `engineer` | which agent implements the change (default: `engineer`) |
| `architecture` | path to the doc with the repo's rules (e.g. `AGENTS.md`) — passed to every agent |
| `build` / `test` / `lint` / `lint_fix` / `run` | commands the agents run |
| `branch` | branch naming pattern |
| `pr` | how to open the PR (default: `gh pr create`) |
| `spec_tool` | `none` (default) or `openspec` |
| `verify_script` | the repo's verify script (default: `.claude/verify.sh`) |
| `capture_dir` | scratch change dirs and verify evidence (outside the repo) |
| `verify_rounds` | max verify-script failures per review round before asking the user (default: `3`) |
| `review_rounds` | max reviewer rounds before asking the user (default: `3`) |

If `.claude/perform-task.md` is missing, tell the user the repo isn't set up
for `perform-task` yet and offer to scaffold it from the templates; stop.
Also confirm the project defines the engineer agent named by `engineer`
(default `.claude/agents/engineer.md`) and an executable `verify_script`
(default `.claude/verify.sh`). If either is missing, stop and say so; offer to
scaffold the script from `plugin/templates/verify.sh`.

- **Names:** derive a kebab-case `<name>` for the change and a branch from the
  `branch` pattern in the config (substitute `<name>`/`<snake_case>`). Branch
  from the latest `origin/main` (or the repo's default branch). Never a
  `claude/...` branch.

## 1. Propose (gate: user approval)

Produce a small, direct proposal — key points and the concrete changes only
(files, new classes/interfaces/functions, tests). Keep it short to keep token
usage low.

- **`spec_tool: none`** (default): write `proposal.md` and `tasks.md` (a
  checklist) into a scratch change dir **outside the repo**:
  `<capture_dir>/perform-task/<name>/`. These never enter the repo.
- **`spec_tool: openspec`**: use the OpenSpec CLI instead —
  `openspec new change <name>`, write each artifact from
  `openspec instructions <artifact> --change <name>`, check related specs with
  `openspec list --specs`, and `openspec validate <name> --strict` must pass.
  Install with `npm i -g @fission-ai/openspec` if missing; always run with
  `OPENSPEC_TELEMETRY=0`. (`openspec/changes/` and `openspec/specs/` should be
  gitignored so specs never reach a PR.)

Show the proposal as at most 10 bullets and ask for approval. **No code until
the user approves.** On requested changes: update, re-validate, ask again.

## 2. Steps

Run these in order, one at a time. The engineer and the verify script are the
project's plugin; the rest are the generic agents.

| # | Step | Gate before the next one |
| - | --- | --- |
| 1 | `<engineer>` agent (project plugin, default `engineer`) | every box in `tasks.md` ticked; every open verify failure / reviewer finding addressed |
| 2 | `refactor` agent | `lint` passes |
| 3 | verify script (project plugin, `verify_script`) — **you run it, no agent** | exit code 0 (else verify loop) |
| 4 | `reviewer` agent | verdict `PASS` (else review loop) |
| 5 | `pull-request` agent | PR raised; link returned |

```
        ┌───────────── verify fails (≤ verify_rounds) ─────────────┐
        ▼                                                          │
  engineer → refactor → verify script ──pass──► reviewer ──PASS──► pull-request
        ▲                                          │
        └──────── CHANGES_REQUESTED (≤ review_rounds) ┘
```

**Running the verify script.** From the repo root:

```sh
mkdir -p "<evidence dir>/captures"
CHANGE_NAME=<name> CAPTURE_DIR="<evidence dir>/captures" BASE_REF=origin/<default-branch> \
  <verify_script> > "<evidence dir>/verify-<r>.<v>.log" 2>&1; echo "exit=$?"
```

(`<r>` = review round, `<v>` = verify attempt.) Don't fix anything yourself.
Append to `handoff.md`:

```
## verify (round <r>, attempt <v>)
Result: PASS | FAIL (exit <code>)   Log: <path>
<on FAIL: the failing step name and the last ~40 lines of the log>
```

**Verify loop.** On FAIL, send the work back to the engineer with the
`Verify feedback` line below, then run refactor and the script again. If
attempt `verify_rounds` (default 3) in the same review round still fails,
stop: show the user the failing step and log tail, and ask whether to
continue, fix the script/environment, or abort. If the failure is the
environment, not the code (missing SDK, no device, script TODOs left), stop
and tell the user straight away instead of looping.

**Review loop.** The `reviewer` is read-only and checklist-driven. When its
verdict is `CHANGES_REQUESTED`, start the next review round from step 1 with
the `Review feedback` line below (verify attempts restart at 1). If round
`review_rounds` (default 3) still ends in `CHANGES_REQUESTED`, stop: show the
user the open findings and ask whether to continue, accept them, or abort.
Never skip the reviewer or the script, or open the PR on a failure, without
the user's say-so.

Give each agent this prompt, filled in (only the feedback line that applies):

```
Change: <name>   Branch: <branch>   Draft PR: <yes|no>
Issue: <tracker id, or none>   Review round: <r>   Verify attempt: <v>
Verify feedback: <none | fix the failure in `## verify (round <r>, attempt <v-1>)` in handoff.md>
Review feedback: <none | fix every row of `## reviewer (round <r-1>)` in handoff.md>
Spec: <file path, the task description, or the fetched ticket>
Project config: .claude/perform-task.md (build/test/lint/run/pr commands,
  branch pattern, architecture doc). Read it first.
Shared log: <change dir>/handoff.md — read it, then append your section.
Work in lean mode: follow the lean-mode skill.
```

Where `<change dir>` is `openspec/changes/<name>/` under OpenSpec, else
`<capture_dir>/perform-task/<name>/`. Verify logs and captures always go to
`<evidence dir>` = `<capture_dir>/perform-task/<name>/` — **outside the repo**
in every `spec_tool` mode, even when `<change dir>` is inside it.

If you run an agent's steps yourself (no subagents), stay in lean mode.

**Shared context.** `<change dir>/handoff.md` is the agents' shared log. Each
appends a `## <agent>` section: what it did, files changed, command results,
open issues. Read it after each agent; if it reports a failed gate, send the
work back to the engineer (verify failures and reviewer findings both go
there), then continue.

**No subagents?** If you can't spawn agents, run each agent file's
instructions yourself as a step, in the same order, with the same gates and
the same `handoff.md` entries.

**Toolchain not available here?** Some builds need an SDK/toolchain that isn't
on this machine (e.g. an Android SDK, a device). If an agent reports the
command missing, run that agent's build/test steps where the toolchain is
(e.g. the user's machine via a Remote Control session), on the same branch.

## 3. Report

Reply to the user with the PR link, the final verify result, the number of
verify attempts and review rounds, and any captures (from
`<evidence dir>/captures`) to drag into the PR.

## 4. Archive (after merge, OpenSpec only)

When the PR is merged and `spec_tool: openspec`: `openspec archive <name>` to
fold the change's delta specs into `openspec/specs/`.
