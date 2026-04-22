#!/usr/bin/env bash
# =============================================================================
# ralph.sh — Ralph Wiggum iterative Claude Code runner
#
# Usage:
#   ./ralph.sh [OPTIONS]
#
# Options:
#   -p, --prompt  FILE    Prompt file to prepend to every Claude call
#                         (default: prompt.md)
#   -l, --plan    FILE    Plan file that tracks iteration steps
#                         (default: plan.md)
#   -m, --max     N       Maximum number of iterations (default: 20)
#   -d, --delay   SECS    Seconds to wait between iterations (default: 5)
#   -n, --dry-run         Print each Claude command but don't execute it
#   -h, --help            Show this help message
#
# Requirements:
#   • claude CLI installed and authenticated  (npm i -g @anthropic-ai/claude-code)
#   • bash 4+
#
# How it works:
#   1. Read prompt.md for global context.
#   2. Find the first unchecked step ("- [ ]") in plan.md.
#   3. Build a prompt = global_context + current_step.
#   4. Call `claude --print <prompt>` to let Claude make the code change.
#   5. Mark the step done ("- [x]") in plan.md.
#   6. Commit the change with `git commit -am "ralph: <step title>"`.
#   7. Repeat until all steps are done or --max is reached.
# =============================================================================

set -euo pipefail

# ── defaults ──────────────────────────────────────────────────────────────────
PROMPT_FILE="prompt.md"
PLAN_FILE="plan.md"
MAX_ITERATIONS=20
DELAY=5
DRY_RUN=false

# ── colours ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

log()  { echo -e "${CYAN}[ralph]${RESET} $*"; }
ok()   { echo -e "${GREEN}[ralph ✓]${RESET} $*"; }
warn() { echo -e "${YELLOW}[ralph !]${RESET} $*"; }
err()  { echo -e "${RED}[ralph ✗]${RESET} $*" >&2; }

# ── argument parsing ──────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    -p|--prompt)  PROMPT_FILE="$2";  shift 2 ;;
    -l|--plan)    PLAN_FILE="$2";    shift 2 ;;
    -m|--max)     MAX_ITERATIONS="$2"; shift 2 ;;
    -d|--delay)   DELAY="$2";        shift 2 ;;
    -n|--dry-run) DRY_RUN=true;      shift   ;;
    -h|--help)
      sed -n '/^# Usage/,/^# ====/p' "$0" | grep -v '^# ====' | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) err "Unknown option: $1"; exit 1 ;;
  esac
done

# ── preflight checks ──────────────────────────────────────────────────────────
[[ -f "$PROMPT_FILE" ]] || { err "Prompt file not found: $PROMPT_FILE"; exit 1; }
[[ -f "$PLAN_FILE"   ]] || { err "Plan file not found: $PLAN_FILE";     exit 1; }

if ! command -v claude &>/dev/null && [[ "$DRY_RUN" == false ]]; then
  err "claude CLI not found. Install it with:"
  err "  npm install -g @anthropic-ai/claude-code"
  exit 1
fi

# ── helpers ───────────────────────────────────────────────────────────────────

# Return the line number of the first unchecked step, or empty string if none.
next_step_line() {
  grep -n '^- \[ \]' "$PLAN_FILE" 2>/dev/null | head -1 | cut -d: -f1 || true
}

# Extract the step title (the text after "- [ ] **Step N —**").
step_title() {
  local line="$1"
  sed -n "${line}p" "$PLAN_FILE" \
    | sed 's/^- \[ \] \*\*//; s/\*\*.*$//'
}

# Extract the full step block (title line + following description lines
# until the next list item or blank line that precedes one).
step_body() {
  local start="$1"
  local total
  total=$(wc -l < "$PLAN_FILE")
  local end=$(( start + 1 ))
  while [[ $end -le $total ]]; do
    local ln
    ln=$(sed -n "${end}p" "$PLAN_FILE")
    # Stop at the next checklist item or section separator
    [[ "$ln" =~ ^-\ \[  ]] && break
    [[ "$ln" =~ ^---     ]] && break
    (( end++ ))
  done
  sed -n "${start},$((end-1))p" "$PLAN_FILE"
}

# Mark the step at the given line as done.
mark_done() {
  local line="$1"
  # In-place replace only that line
  if [[ "$(uname)" == "Darwin" ]]; then
    sed -i '' "${line}s/^- \[ \]/- [x]/" "$PLAN_FILE"
  else
    sed -i    "${line}s/^- \[ \]/- [x]/" "$PLAN_FILE"
  fi
}

# ── main loop ─────────────────────────────────────────────────────────────────
GLOBAL_CONTEXT=$(cat "$PROMPT_FILE")

echo -e "\n${BOLD}╔══════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║        Ralph Wiggum — Starting up        ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════╝${RESET}\n"
log "Prompt file : $PROMPT_FILE"
log "Plan file   : $PLAN_FILE"
log "Max iters   : $MAX_ITERATIONS"
log "Delay       : ${DELAY}s"
log "Dry run     : $DRY_RUN"
echo ""

iteration=0

while [[ $iteration -lt $MAX_ITERATIONS ]]; do
  STEP_LINE=$(next_step_line)

  if [[ -z "$STEP_LINE" ]]; then
    ok "All steps in $PLAN_FILE are complete! 🎉"
    break
  fi

  (( iteration++ )) || true
  TITLE=$(step_title "$STEP_LINE")
  BODY=$(step_body  "$STEP_LINE")

  echo -e "${BOLD}── Iteration $iteration / $MAX_ITERATIONS ─────────────────────────────${RESET}"
  log "Step  : ${YELLOW}${TITLE}${RESET}"
  echo ""

  # Build the full prompt we'll send to Claude
  FULL_PROMPT="$(cat <<EOF
=== GLOBAL CONTEXT (from $PROMPT_FILE) ===
$GLOBAL_CONTEXT

=== CURRENT TASK ===
$BODY

Please implement this step exactly as described. Make all necessary file
changes. Do not ask clarifying questions — just implement it.
EOF
)"

  if [[ "$DRY_RUN" == true ]]; then
    warn "DRY RUN — would execute:"
    echo "  claude --print \"<prompt>\""
    echo "  Prompt preview (first 300 chars):"
    echo "${FULL_PROMPT:0:300}"
    echo "  ..."
  else
    log "Calling claude CLI…"
    # --print makes Claude output its response to stdout and exit (non-interactive)
    echo "$FULL_PROMPT" | claude --print || {
      err "Claude exited with a non-zero status on iteration $iteration"
      exit 1
    }
  fi

  # Mark the step done in plan.md
  mark_done "$STEP_LINE"
  ok "Marked step as done in $PLAN_FILE"

  # Commit the changes
  if git diff --quiet && git diff --cached --quiet; then
    warn "No git changes to commit for this step."
  else
    if [[ "$DRY_RUN" == true ]]; then
      warn "DRY RUN — would run: git commit -am \"ralph: ${TITLE}\""
    else
      git add -A
      git commit -m "ralph: ${TITLE}" || warn "git commit failed (maybe nothing changed)"
      ok "Committed: ralph: ${TITLE}"
    fi
  fi

  # Delay before next iteration (be kind to API rate limits)
  if [[ $iteration -lt $MAX_ITERATIONS ]] && [[ -n "$(next_step_line)" ]]; then
    log "Waiting ${DELAY}s before next iteration…"
    sleep "$DELAY"
  fi

  echo ""
done

if [[ $iteration -ge $MAX_ITERATIONS ]]; then
  warn "Reached max iterations ($MAX_ITERATIONS). Re-run ralph.sh to continue."
fi

echo -e "${BOLD}╔══════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║           Ralph Wiggum — Done            ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════╝${RESET}\n"
