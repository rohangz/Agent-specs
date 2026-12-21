<!--
  perform-task plugin config.  Copy to `<your-repo>/.claude/perform-task.md`
  and fill in the values for this repo.  The generic Claude-specs skills and
  agents (perform-task, verify, refactor, reviewer, pull-request) read this
  file to learn how to build, test, lint, run, branch and open a PR here — so
  one workflow works on any stack.  Keep values as literal shell commands.
-->

# perform-task config

## Engineer

- **engineer:** `engineer`
  <!-- The project's engineer agent (what "implement" means here). Lives at
       .claude/agents/<engineer>.md. Scaffold from plugin/templates/engineer.md. -->
- **architecture:** `AGENTS.md`
  <!-- Path to the doc holding this repo's module/boundary/convention/test
       rules. Passed to the engineer, refactor and reviewer agents. -->

## Commands

- **build:** `# e.g. ./gradlew assembleDebug   |   npm run build   |   go build ./...`
- **test:** `# e.g. ./gradlew test             |   npm test        |   pytest`
- **lint:** `# e.g. ./gradlew lintKotlin --continue | npm run lint | ruff check . && black --check .`
- **lint_fix:** `# e.g. ./gradlew ktlintFormat |   npm run lint:fix | ruff check --fix . && black .`  (optional)
- **run:** `# e.g. install+launch the app, or `npm run dev` / `go run .`  (optional; your verify script may use it)`

## Issue tracker  (optional)

Lets `perform-task` take an issue ID as the spec, fetch the ticket as the
proposal source, and link the PR back to it. Leave `type: none` to skip.

- **type:** `none`
  <!-- none | github | jira | azure-devops | linear | <other> -->
- **access:** `mcp`
  <!-- How the agent reaches the tracker:
       mcp     = a connected MCP server exposes the tracker's tools
       browser = sign in through the browser (claude-in-chrome) and read the issue
       cli     = a local CLI (e.g. `gh issue view`, `az boards work-item show`) -->
- **mcp_server:** `# name of the MCP server, if access: mcp (e.g. "Atlassian", "Azure DevOps")`
- **id_pattern:** `# how IDs look, so a spec arg is recognised as one — e.g. PROJ-123 (Jira), AB#1234 (ADO), #123 (GitHub)`
- **fetch:** `# access: cli only — command to print an issue, <id> substituted. e.g. gh issue view <id> --json title,body`
- **link_back:** `true`
  <!-- Reference the issue ID in the PR title/body; comment the PR link on the
       issue when the tracker supports it. -->

If `access` is `mcp` but no matching server is connected, or `browser` but the
agent isn't signed in, `perform-task` stops and asks the user to connect the
MCP server or authorise in the browser before continuing.

## Workflow

- **branch:** `<user>/<snake_case>`
  <!-- Branch naming pattern. `<name>` = kebab change name, `<snake_case>` =
       underscored. Branch from the default branch; never a claude/... branch. -->
- **pr:** `gh pr create --title "<title>" --body-file <summary.md> --base main`
  <!-- Default is `gh pr create`. Override with the repo's own PR mechanism
       (e.g. a build-system task) if it has one. `--draft` is added for drafts. -->
- **spec_tool:** `none`
  <!-- `none` = proposal is a plain proposal.md/tasks.md in capture_dir.
       `openspec` = use the OpenSpec CLI (openspec/ must be gitignored). -->
- **verify_script:** `.claude/verify.sh`
  <!-- Your repo's verification script (build, tests, e2e/device checks).
       Scaffold from plugin/templates/verify.sh. Exit 0 = pass. Evidence goes
       to $CAPTURE_DIR. perform-task runs it after refactor. -->
- **verify_rounds:** `3`
  <!-- Max engineer → refactor → verify-script attempts per review round
       before the workflow stops and asks you about the failure. -->
- **review_rounds:** `3`
  <!-- Max reviewer rounds before the workflow stops and asks you about the
       reviewer's open findings. -->
- **capture_dir:** `~/claude-specs-artifacts/<repo-name>`
  <!-- Where the verify script saves screenshots/recordings and where scratch
       specs/handoff.md live. Must be OUTSIDE the repo; never committed. -->
