#!/usr/bin/env bash
# Install auto-trace-export as a *global* SessionEnd hook under ~/.grok/hooks/.
#
# Prefer this when using the released `grok` binary: plugin hooks only join the
# live session registry after a mid-session hooks/plugins reload on some builds.
# Global hooks always load at session start.
#
# Usage (one-liner — downloads the hook script from GitHub):
#   curl -fsSL https://raw.githubusercontent.com/status-401-unauthorized/auto-trace-export/main/install.sh | bash
#
# From a clone (uses local files, no network):
#   ./install.sh
#
# Optional env:
#   GROK_HOME                         install base (default: ~/.grok)
#   AUTO_TRACE_EXPORT_RAW_BASE        raw GitHub base for remote fetch
#                                     (default: …/auto-trace-export/main)
#   AUTO_TRACE_EXPORT_REF             branch/tag/sha when using default base
#                                     (default: main)
set -euo pipefail

OWNER_REPO="status-401-unauthorized/auto-trace-export"
REF="${AUTO_TRACE_EXPORT_REF:-main}"
RAW_BASE="${AUTO_TRACE_EXPORT_RAW_BASE:-https://raw.githubusercontent.com/${OWNER_REPO}/${REF}}"

GROK_HOME_DIR="${GROK_HOME:-$HOME/.grok}"
HOOKS_DIR="${GROK_HOME_DIR}/hooks"
SCRIPT_DST="${HOOKS_DIR}/export-trace-local.sh"
JSON_DST="${HOOKS_DIR}/export-trace-on-session-end.json"
SCRIPT_NAME="export-trace-local.sh"
REMOTE_SCRIPT_URL="${RAW_BASE}/hooks/${SCRIPT_NAME}"

download() {
  local url="$1"
  local dest="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --retry 3 --retry-delay 1 "$url" -o "$dest"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$dest" "$url"
  else
    echo "error: need curl or wget to download ${url}" >&2
    exit 1
  fi
}

json_escape() {
  # shellcheck disable=SC2001
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

# Resolve a local hooks/export-trace-local.sh when install.sh is executed from a clone.
# curl|bash typically has BASH_SOURCE as empty/"bash"/"-" — treat that as remote install.
SCRIPT_SRC=""
SELF="${BASH_SOURCE[0]:-}"
if [[ -n "$SELF" && "$SELF" != "bash" && "$SELF" != "-" && -f "$SELF" ]]; then
  REPO_ROOT="$(cd "$(dirname "$SELF")" && pwd)"
  if [[ -f "${REPO_ROOT}/hooks/${SCRIPT_NAME}" ]]; then
    SCRIPT_SRC="${REPO_ROOT}/hooks/${SCRIPT_NAME}"
  fi
fi

mkdir -p "$HOOKS_DIR"

if [[ -n "$SCRIPT_SRC" ]]; then
  echo "Installing from local tree: $SCRIPT_SRC"
  cp -f "$SCRIPT_SRC" "$SCRIPT_DST"
else
  echo "Installing from remote: $REMOTE_SCRIPT_URL"
  TMP="$(mktemp "${TMPDIR:-/tmp}/export-trace-local.XXXXXX")"
  # shellcheck disable=SC2064
  trap 'rm -f "$TMP"' EXIT
  if ! download "$REMOTE_SCRIPT_URL" "$TMP"; then
    echo "error: failed to download ${REMOTE_SCRIPT_URL}" >&2
    exit 1
  fi
  # Basic sanity: expect a bash shebang (avoid HTML error pages).
  if ! head -n 1 "$TMP" | grep -q '^#!'; then
    echo "error: downloaded file does not look like a script (bad URL or network?)" >&2
    exit 1
  fi
  cp -f "$TMP" "$SCRIPT_DST"
  rm -f "$TMP"
  trap - EXIT
fi

chmod +x "$SCRIPT_DST"

CMD_JSON="$(json_escape "$SCRIPT_DST")"

cat > "$JSON_DST" <<JSON
{
  "hooks": {
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "${CMD_JSON}",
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
