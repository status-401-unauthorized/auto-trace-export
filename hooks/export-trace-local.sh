#!/usr/bin/env bash
# SessionEnd hook: export a local session trace archive after quit.
# Detaches so export can finish past Grok's ~10s session-flush grace.
#
# Cross-platform: Linux, Linux/WSL2, macOS (bash + standard POSIX tools).
# Requires: grok on PATH (or ~/.grok/bin/grok). No jq dependency.
set -euo pipefail

timestamp() {
  # GNU date supports -Iseconds; macOS BSD date does not.
  date -Iseconds 2>/dev/null || date '+%Y-%m-%dT%H:%M:%S%z' 2>/dev/null || date
}

# Drain stdin (full event JSON); keep for sessionId fallback.
INPUT=$(cat || true)

SID="${GROK_SESSION_ID:-}"
if [[ -z "$SID" && -n "$INPUT" ]]; then
  if command -v jq >/dev/null 2>&1; then
    SID=$(printf '%s' "$INPUT" | jq -r '.sessionId // empty' 2>/dev/null || true)
  else
    # Minimal JSON extract without jq (first sessionId string value).
    SID=$(printf '%s' "$INPUT" \
      | tr '\n' ' ' \
      | sed -n 's/.*"sessionId"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
      | head -n 1)
  fi
fi

# Nothing to export
if [[ -z "$SID" || "$SID" == "null" ]]; then
  exit 0
fi

# Prefer plugin data dir (writable when installed as a plugin); fall back to GROK_HOME.
if [[ -n "${GROK_PLUGIN_DATA:-}" ]]; then
  LOG_DIR="${GROK_PLUGIN_DATA}"
elif [[ -n "${CLAUDE_PLUGIN_DATA:-}" ]]; then
  LOG_DIR="${CLAUDE_PLUGIN_DATA}"
else
  LOG_DIR="${GROK_HOME:-$HOME/.grok}/logs"
fi
LOG="${LOG_DIR}/auto-trace-export.log"
mkdir -p "$LOG_DIR"

# Prefer installed grok on PATH; fall back to known install location.
TRACE_BIN="$(command -v grok 2>/dev/null || true)"
if [[ -z "$TRACE_BIN" && -x "${HOME}/.grok/bin/grok" ]]; then
  TRACE_BIN="${HOME}/.grok/bin/grok"
fi
if [[ -z "$TRACE_BIN" ]]; then
  echo "$(timestamp) ERROR: grok not found; cannot export session $SID" >>"$LOG"
  exit 0
fi

echo "$(timestamp) starting local trace export session_id=$SID via $TRACE_BIN" >>"$LOG"

# nohup + background: survive SessionEnd flush / parent exit
# Prefer nohup when available; otherwise bare background is still better than blocking exit.
if command -v nohup >/dev/null 2>&1; then
  nohup "$TRACE_BIN" trace --local "$SID" >>"$LOG" 2>&1 &
else
  "$TRACE_BIN" trace --local "$SID" >>"$LOG" 2>&1 &
fi
exit 0
