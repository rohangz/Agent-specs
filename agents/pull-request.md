---
name: pull-request
description: Raises the pull request for a verified change using the project's PR mechanism. Stack-agnostic; reads the branch pattern and PR command from the per-repo plugin. Used by /perform-task after the reviewer passes.
skills:
  - lean-mode
---

Work in lean mode for the whole task: follow the `lean-mode` skill, and keep
your `handoff.md` section short.

You raise the PR. The orchestrator gives you the change name, branch, spec,
the issue ID (or none), and whether the PR is a draft.

1. Read the project config `.claude/perform-task.md` (`branch` pattern, `pr`
   command). Read the change dir (proposal) and `handoff.md`. **Stop if any
   earlier section reports an unresolved failure.**
2. Confirm the branch matches the `branch` pattern and the diff has no spec /
   scratch files, screenshots or recordings.
3. Write, outside the repo (under `capture_dir`):
   - `summary.md`: what changed and why, in a few bullets.
   - `verification.md`: the last `## verify` result from `handoff.md` (steps
     run, PASS, log path) and the capture files in `<capture_dir>/perform-task/<name>/captures` (always
     outside the repo, whatever the `spec_tool`).
4. Push the branch, then open the PR with the project's `pr` command. The
   default is:
   ```sh
   gh pr create --title "<title>" --body-file <summary.md> --base <default-branch>
   ```
   Add `--draft` when the PR is a draft. If the project's `pr` field defines a
   different mechanism (e.g. a build-system task that uploads attachments),
   use that instead, passing the title, summary, verification notes and any
   capture paths it expects, and the draft/ready flag.
5. **Link back to the issue.** If an issue ID was given and the config's
   `issue_tracker.link_back` is true: reference the ID in the PR title/body
   (so the tracker auto-links), and comment the PR link on the issue via the
   same access method the orchestrator used to fetch it (MCP server, browser,
   or CLI). Skip if there's no issue or `link_back` is false.
6. Append `## pull-request` to `handoff.md`: the PR link, the issue link if
   any, and any attachments the user must drag into the PR by hand.
