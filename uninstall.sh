#!/usr/bin/env bash
# Remove the global-hook install created by install.sh (does not uninstall the plugin).
set -euo pipefail
GROK_HOME_DIR="${GROK_HOME:-$HOME/.grok}"
HOOKS_DIR="${GROK_HOME_DIR}/hooks"
rm -f "${HOOKS_DIR}/export-trace-on-session-end.json" \
      "${HOOKS_DIR}/export-trace-local.sh"
echo "Removed global auto-trace-export hooks from ${HOOKS_DIR}"
echo "If you also installed the plugin: grok plugin uninstall auto-trace-export --confirm"
