---
name: spec-init
description: Set up the perform-task workflow in the current repo — scaffold its .claude/ plugin (config + engineer and review agents) from the Claude-specs boilerplate, then fill in the platform-level specifics (commands, branch, PR, issue tracker, architecture rules). Use when the user runs /spec-init or asks to set up perform-task / Claude-specs in a repo.
---

# spec-init — set up perform-task in this repo

The Claude-specs workflow is generic. A repo opts in by owning its own
`.claude/` plugin: the **boilerplate stays**, the **platform-level parts
change**. This skill scaffolds that plugin and interviews the user for the
specifics. Run it from the root of the target repo (not the Claude-specs repo).

Find the Claude-specs repo (these templates): it's where this skill lives —
`plugin/templates/` and `agents/` next to `skills/spec-init/`. Resolve that
path once at the start.

## 1. Detect what you can, ask for the rest

Inspect the repo and propose defaults; confirm with the user rather than
guessing silently.

- **Stack & commands** — from lockfiles/build files decide `build`, `test`,
  `lint`, `lint_fix`, `run`:
  - Gradle (`gradlew`) · Node (`package.json` scripts) · Python
    (`pyproject.toml`/`ruff`/`pytest`) · Go (`go.mod`) · Rust (`Cargo.toml`) · …
- **Architecture doc** — look for `AGENTS.md`, `CLAUDE.md`, `ARCHITECTURE.md`,
  `CONTRIBUTING.md`. Use it as `architecture`; if none exists, say so — the
  engineer needs one, offer to start a short `AGENTS.md`.
- **Branch & default branch** — read the git remote and default branch; derive
  a `branch` pattern (`<user>/<snake_case>` by default).
- **PR mechanism** — default `gh pr create`. If the repo has its own PR tooling
  (a build-system task, a script), use that.
- **Issue tracker** — ask: none / GitHub / Jira / Azure DevOps / Linear / other.
  If not none, ask how the agent should reach it: an **MCP server**, **browser
  sign-in**, or a **CLI** — and capture `id_pattern`. Tell the user that at run
  time `perform-task` will prompt to connect the MCP server or authorise in the
  browser if access isn't ready; nothing to wire up now.
- **Spec tool** — `none` (default) or `openspec`.
- **capture_dir** — an out-of-repo path for artifacts/scratch.

## 2. Write the plugin into `.claude/`

Create (don't overwrite without asking):

- **`.claude/perform-task.md`** — from `plugin/templates/project.md`, filled in
  with the answers above.
- **`.claude/agents/engineer.md`** — from `plugin/templates/engineer.md`. This
  is the one agent with no sensible default: walk the user through the
  stack/architecture rules (or point it at the `architecture` doc) and leave
  clear TODOs for anything unanswered. **Do not invent architecture rules.**
- **`.claude/verify.sh`** — from `plugin/templates/verify.sh`, `chmod +x`.
  Fill its steps with the detected `build`/`test` commands and any e2e/device
  checks the user names; it must exit non-zero on failure and save evidence
  only under `$CAPTURE_DIR`. Run it once to confirm it works; leave the TODO
  exit in place for anything unanswered so it can't pass by accident.
- **The generic agents**, so the repo owns and can edit them:
  `.claude/agents/refactor.md`, `reviewer.md`, `pull-request.md` — copied from
  the Claude-specs `agents/`. These are boilerplate; they read the config, so
  they usually need no edits. (Alternative: skip the copies and rely on the
  globally-installed agents. Ask which the user prefers; default is to copy so
  the repo is self-contained.)

Also ensure the global skills are reachable (`perform-task`, `verify`,
`lean-mode` installed in `~/.claude/skills`, or vendored). If they aren't
installed, tell the user how (see the Claude-specs README) — don't copy skills
into the repo unless they ask.

## 3. Confirm

Show the user:
- the files written,
- the resolved commands and settings (as a short list),
- what still needs their input in `engineer.md` (the TODOs), and
- how to run it: `/perform-task <spec | description | issue id> [--draft]`.

Remind them the engineer agent is theirs to own — the platform-level parts
(commands, PR, tracker) live in `perform-task.md`; the stack/architecture rules
live in `engineer.md`.
