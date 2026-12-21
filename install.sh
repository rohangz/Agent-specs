#!/usr/bin/env bash
# Install Claude-specs globally for every coding agent on this machine.
#
#   Claude Code  -> symlinks skills into ~/.claude/skills and agents into
#                   ~/.claude/agents (native skill/agent auto-trigger).
#   Other agents -> a managed "Claude-specs workflows" block, pointing at the
#                   repo, appended to the agent's global context file (Codex
#                   ~/.codex/AGENTS.md, Gemini ~/.gemini/GEMINI.md). These
#                   agents read the skill files on demand.
#
# Re-running is safe: symlinks are refreshed and each managed block is replaced
# in place (delimited by CLAUDE-SPECS:BEGIN/END). Nothing else in a file is
# touched. Uninstall: ./install.sh --uninstall.
#
# Agents without a stable global context file (Cursor, Copilot, Aider, …) use
# the same block per-project — see the printed note and README.

set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="${1:-install}"

log() { printf '  %s\n' "$*"; }

link() { # src dst
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    mv "$2" "$2.pre-claude-specs.bak"
    log "backed up existing $2 -> $2.pre-claude-specs.bak"
  fi
  ln -sfn "$1" "$2"
  log "linked $2"
}

# Replace (or remove, if BLOCK empty) the managed block in a file.
apply_block() { # file block
  local file="$1" block="$2" tmp
  mkdir -p "$(dirname "$file")"; touch "$file"
  tmp="$(mktemp)"
  awk '/<!-- CLAUDE-SPECS:BEGIN/{skip=1} !skip{print} /<!-- CLAUDE-SPECS:END/{skip=0}' "$file" > "$tmp"
  # drop trailing blank lines
  awk 'NF{last=NR} {lines[NR]=$0} END{for(i=1;i<=last;i++)print lines[i]}' "$tmp" > "$file"
  if [ -n "$block" ]; then
    [ -s "$file" ] && printf '\n' >> "$file"
    printf '%s\n' "$block" >> "$file"
  fi
  log "updated managed block in $file"
}

BLOCK="$(sed "s#{{REPO}}#$REPO#g" "$REPO/install/agents-block.md")"

if [ "$MODE" = "--project" ]; then
  echo "Adding Claude-specs block to $(pwd)/AGENTS.md"
  apply_block "$(pwd)/AGENTS.md" "$BLOCK"
  echo "Done. Cursor, Copilot and most agents read AGENTS.md in the repo root."
  exit 0
fi

if [ "$MODE" = "--uninstall" ]; then
  echo "Uninstalling Claude-specs..."
  for s in perform-task spec-init verify lean-mode; do
    [ -L "$HOME/.claude/skills/$s" ] && rm "$HOME/.claude/skills/$s" && log "removed ~/.claude/skills/$s"
  done
  for a in refactor verifier reviewer pull-request; do
    [ -L "$HOME/.claude/agents/$a.md" ] && rm "$HOME/.claude/agents/$a.md" && log "removed ~/.claude/agents/$a.md"
  done
  [ -f "$HOME/.codex/AGENTS.md" ] && apply_block "$HOME/.codex/AGENTS.md" ""
  [ -f "$HOME/.gemini/GEMINI.md" ] && apply_block "$HOME/.gemini/GEMINI.md" ""
  echo "Done."
  exit 0
fi

echo "Installing Claude-specs from $REPO"

# --- Claude Code: native skills + agents -------------------------------------
if [ -d "$HOME/.claude" ] || command -v claude >/dev/null 2>&1; then
  echo "Claude Code:"
  for s in perform-task spec-init verify lean-mode; do link "$REPO/skills/$s" "$HOME/.claude/skills/$s"; done
  for a in refactor reviewer pull-request; do link "$REPO/agents/$a.md" "$HOME/.claude/agents/$a.md"; done
  # retired agents: drop their old symlinks
  for a in verifier; do
    [ -L "$HOME/.claude/agents/$a.md" ] && rm "$HOME/.claude/agents/$a.md" && log "removed retired ~/.claude/agents/$a.md"
  done
fi

# --- Codex: global AGENTS.md -------------------------------------------------
if [ -d "$HOME/.codex" ] || command -v codex >/dev/null 2>&1; then
  echo "Codex:"; apply_block "$HOME/.codex/AGENTS.md" "$BLOCK"
fi

# --- Gemini CLI: global GEMINI.md --------------------------------------------
if [ -d "$HOME/.gemini" ] || command -v gemini >/dev/null 2>&1; then
  echo "Gemini CLI:"; apply_block "$HOME/.gemini/GEMINI.md" "$BLOCK"
fi

# --- Agents with no stable global file: project-level -------------------------
if command -v cursor-agent >/dev/null 2>&1 || [ -d "$HOME/.cursor" ] \
   || [ -d "$HOME/.config/github-copilot" ] || command -v aider >/dev/null 2>&1; then
  echo "Cursor / Copilot / Aider: no global context file — add the block per project."
  log "run from a repo:  ./install.sh --project   (writes the block into that repo's AGENTS.md)"
fi

echo
echo "Done. Other agents read the skill files on demand from: $REPO"
