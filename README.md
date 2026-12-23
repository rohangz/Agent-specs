# Claude-specs

My reusable coding-agent **skills** and **workflows**, kept generic so they work
across any project and any agent (Claude Code, Codex, Gemini CLI, Cursor, …; see
_Install globally_). The centrepiece is `perform-task`: a fixed pipeline —
**propose → engineer → refactor → verify script → review → pull request** —
with verify failures and review findings looping back to the engineer — where everything
stack-specific is supplied by each repo as a small **plugin**. The engineer
(what "implement" means) is defined per repo; the rest of the pipeline is
shared.

## Layout

```
skills/
  perform-task/     orchestrates the pipeline (stack-agnostic)
  spec-init/        scaffolds a repo's .claude/ plugin on clone, then interviews for specifics
  verify/           runs a project's lint/format + tests and fixes findings
  lean-mode/        low-token working style; perform-task and every agent use it
agents/
  refactor.md       cleans up a change, gets lint/build/tests green (boilerplate)
  reviewer.md       read-only checklist review; loops back to engineer (boilerplate)
  pull-request.md   raises the PR, links it back to the issue       (boilerplate)
plugin/
  templates/
    engineer.md     template for a repo's own engineer agent
    verify.sh       template for a repo's own verify script (build, tests, e2e)
    project.md      template for a repo's perform-task config
examples/
  android/          worked plugin (Gradle + OpenSpec + GitHub issues), from AndroidAiAutomator
```

## Install globally (any agent)

The skills and agents are plain Markdown, so they work with any coding agent —
not just Claude Code. One installer wires up every agent on the machine:

```sh
./install.sh
```

- **Claude Code** — symlinks the skills into `~/.claude/skills` and the agents
  into `~/.claude/agents`, so they auto-trigger natively. Symlinks mean edits in
  this repo take effect everywhere.
- **Codex, Gemini CLI** — appends a small managed *Claude-specs workflows* block
  (delimited by `CLAUDE-SPECS:BEGIN/END`) to the agent's global context file
  (`~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`). The block points at this repo;
  the agent reads a skill file on demand when a task matches — nothing is
  preloaded, so the always-on cost stays tiny.
- **Cursor, Copilot, Aider & co.** — these have no stable *global* context file,
  so add the block per project: run `./install.sh --project` from a repo to
  write it into that repo's `AGENTS.md` (which Cursor, Copilot and most agents
  read).

Re-running is safe (symlinks refreshed, each managed block replaced in place).
`./install.sh --uninstall` removes the symlinks and blocks. Only the agents
actually present are touched; existing non-symlink files are backed up to
`*.pre-claude-specs.bak`.

The non-Claude block lives at `install/agents-block.md` — the single source for
the agent-neutral pointer.

## Set up a repo (the plugin)

The global skills carry the *workflow*; each repo supplies the *how*. On a
fresh clone of a target repo, run **`/spec-init`** — it scaffolds the repo's
`.claude/` plugin from the boilerplate and interviews you for the
platform-level specifics, then you're ready to `/perform-task`.

What a repo ends up owning:

1. **`.claude/perform-task.md`** — config: build/test/lint/run commands, branch
   pattern, PR mechanism, architecture-doc path, spec tool, and the issue
   tracker (see below). This is the *platform-level* stuff that changes per repo.
2. **`.claude/agents/engineer.md`** — the pluggable part: the repo's own
   engineer agent with its stack/architecture rules. Swap the engineer and the
   same pipeline builds a different kind of project.
3. **`.claude/verify.sh`** — the repo's own verification script: build, unit
   tests, e2e/device checks, evidence into `$CAPTURE_DIR`. Exit 0 = verified.
   `perform-task` runs it after `refactor` and loops back to the engineer on
   failure. Start from `plugin/templates/verify.sh`.
4. **`.claude/agents/{refactor,reviewer,pull-request}.md`** — boilerplate copied
   in so the repo is self-contained and can edit them; they read the config and
   usually need no changes. (Or rely on the globally-installed copies.)

Then run `/perform-task <spec file | description | issue id> [--draft]`.

Doing it by hand instead of `/spec-init`: copy `plugin/templates/project.md`
and `plugin/templates/engineer.md` into `.claude/`, copy `plugin/templates/verify.sh` to `.claude/verify.sh`, copy the three agents from
`agents/`, and fill them in. See `examples/android/` for a complete worked
plugin.

## Issue trackers (Jira, Azure DevOps, GitHub, Linear, …)

`perform-task` accepts an issue ID as the spec (e.g. `PROJ-123`, `AB#1234`,
`#12`). The repo's `perform-task.md` says which tracker and how the agent
reaches it — a connected **MCP server**, **browser sign-in**, or a **CLI**. If
access isn't ready at run time, the workflow stops and asks you to connect the
MCP server or authorise in the browser; nothing is hardcoded. When done, the
PR is linked back to the ticket.

## Credits

The spec-driven workflow at the heart of this repo was shaped by
[**OpenSpec**](https://github.com/fission-ai/openspec) (`@fission-ai/openspec`)
— its propose → validate → implement → archive flow is the model `perform-task`
generalises, and OpenSpec remains a first-class `spec_tool` option here. Thanks
to the OpenSpec authors.

OpenSpec is a separate project, © Fission AI Inc, under its own
[MIT licence](https://github.com/Fission-AI/OpenSpec/blob/main/LICENSE). None of
its code or text is included in this repo.

## Licence

[MIT](LICENSE) © Rohan Mehrotra. You can use, change and share this; keep the
copyright and licence notice in copies.

## Notes

- `spec_tool: openspec` uses the OpenSpec CLI (`@fission-ai/openspec`) for the
  proposal step; `none` (default) writes a plain proposal/tasks checklist in an
  out-of-repo scratch dir. OpenSpec also installs `openspec-*` helper skills
  into a repo — those are CLI-generated and not vendored here.
- **Token usage.** `lean-mode` already applies the high-value, no-dependency
  habits (terse output, grep-before-read, line-ranged reads, output filtering,
  context resets, subagent offload, model right-sizing, lazy-loaded
  `references/`). Several community tools go further by compressing context or
  filtering shell output via hooks (e.g. token-optimizer, context-mode,
  token-reducer, RTK); evaluate them on your own repo before relying on their
  savings claims — they're unverified and some are unmaintained.
