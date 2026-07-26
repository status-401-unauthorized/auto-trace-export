#!/usr/bin/env bash
# Install auto-trace-export as a *global* SessionEnd hook under ~/.grok/hooks/.
#
# Prefer this when using the released `grok` binary: plugin hooks only join the
# live session registry after a mid-session hooks/plugins reload on some builds.
# Global hooks always load at session start.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/status-401-unauthorized/auto-trace-export/main/install.sh | bash
#   # or from a clone:
#   ./install.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
GROK_HOME_DIR="${GROK_HOME:-$HOME/.grok}"
HOOKS_DIR="${GROK_HOME_DIR}/hooks"
SCRIPT_SRC="${REPO_ROOT}/hooks/export-trace-local.sh"
SCRIPT_DST="${HOOKS_DIR}/export-trace-local.sh"
JSON_DST="${HOOKS_DIR}/export-trace-on-session-end.json"

if [[ ! -f "$SCRIPT_SRC" ]]; then
  echo "error: missing $SCRIPT_SRC (run from a full clone of auto-trace-export)" >&2
  exit 1
fi

mkdir -p "$HOOKS_DIR"
cp -f "$SCRIPT_SRC" "$SCRIPT_DST"
chmod +x "$SCRIPT_DST"

# Absolute path so the hook works regardless of cwd at SessionEnd.
cat > "$JSON_DST" <<JSON
{
  "hooks": {
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "${SCRIPT_DST}",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
JSON

echo "Installed global SessionEnd hook:"
echo "  $JSON_DST"
echo "  $SCRIPT_DST"
echo
echo "Archives:  \${GROK_HOME:-~/.grok}/trace-exports/"
echo "Log:       \${GROK_HOME:-~/.grok}/logs/auto-trace-export.log"
echo
echo "Start a new grok session (or reload hooks with 'r' in /hooks), then quit to test."
