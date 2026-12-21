<!-- CLAUDE-SPECS:BEGIN (managed by Claude-specs install.sh — edit the repo, not here) -->
## Claude-specs workflows

Reusable, agent-neutral coding workflows live at `{{REPO}}`. They are plain
Markdown instructions — read the relevant file on demand (don't preload them).
When a task matches a trigger below, open that file and follow it.

| Trigger | Read and follow |
| --- | --- |
| Set up / onboard this repo to the workflow | `{{REPO}}/skills/spec-init/SKILL.md` |
| Build/ship a task end to end from a spec, description, or ticket id (PROJ-123 / AB#1234 / #12) | `{{REPO}}/skills/perform-task/SKILL.md` |
| Verify / fix lint, formatting, static analysis, tests | `{{REPO}}/skills/verify/SKILL.md` |
| Keep token usage low (terse, lean tool use) | `{{REPO}}/skills/lean-mode/SKILL.md` |

`perform-task` runs **propose → engineer → refactor → verify script → review**
(each looping back to the engineer on failure) **→ pull request**.
It reads a per-repo plugin at `./.claude/perform-task.md` (commands, branch, PR,
issue tracker, architecture doc), the repo's own `engineer` agent and its
`.claude/verify.sh`; the other
stage agents are in `{{REPO}}/agents/`. If `./.claude/perform-task.md` is
missing, follow `spec-init` first. Full docs: `{{REPO}}/README.md`.
<!-- CLAUDE-SPECS:END -->
