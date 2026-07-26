# auto-trace-export

Grok plugin / hook: on **SessionEnd**, export a **local** session trace archive.

```bash
grok trace --local <SESSION_ID>
```

Output:

```text
~/.grok/trace-exports/<session-id>.tar.gz
```

Works on **Linux**, **Linux via WSL2**, and **macOS**.

## Recommended install (global hook — most reliable)

Plugin hooks are discovered on install, but on some Grok builds they are only
merged into the **live** session hook registry after a mid-session hooks/plugins
reload. Global hooks under `~/.grok/hooks/` always load at session start.

**One-liner** (downloads `install.sh` and `hooks/export-trace-local.sh` from GitHub):

```bash
curl -fsSL https://raw.githubusercontent.com/status-401-unauthorized/auto-trace-export/main/install.sh | bash
```

From a clone (uses local files; no network for the hook script):

```bash
git clone https://github.com/status-401-unauthorized/auto-trace-export.git
cd auto-trace-export
./install.sh
```

Uninstall:

```bash
# if you still have the clone:
./uninstall.sh

# or remove by hand:
rm -f ~/.grok/hooks/export-trace-on-session-end.json ~/.grok/hooks/export-trace-local.sh
```

## Plugin install (from GitHub)

```bash
grok plugin install status-401-unauthorized/auto-trace-export --trust
grok plugin enable auto-trace-export   # if not already enabled
```

Local clone:

```bash
grok plugin install ./auto-trace-export --trust
```

### If SessionEnd does not fire after a plugin-only install

1. In a running session, open `/hooks` (or `/plugins`) and press **`r`** to reload,
   **then** `/quit` — the reload merges plugin hooks into the live registry.
2. Or use `./install.sh` (global hook) instead of / in addition to the plugin.
3. Builds that include the spawn-time plugin-hook merge do not need the reload.

`--trust` is required for plugin hooks/MCP. Verify:

```bash
grok plugin details auto-trace-export
grok inspect   # should list the plugin (and hooks after reload / on fixed builds)
```

## What it does

1. Fires on Grok `SessionEnd`.
2. Resolves the session id from `GROK_SESSION_ID` or the event JSON on stdin.
3. Detaches (`nohup` when available) and runs `grok trace --local <id>` so export
   can finish past Grok’s ~10s session-flush grace on exit.
4. Appends status lines to a log file.

## Logs

| Install path | Log |
|--------------|-----|
| Plugin | `$GROK_PLUGIN_DATA/auto-trace-export.log` when set |
| Global / fallback | `~/.grok/logs/auto-trace-export.log` |

```bash
ls -lt ~/.grok/trace-exports | head
tail -f ~/.grok/logs/auto-trace-export.log
```

## Privacy

The archive is a **full session dump**. Only enable this if you are comfortable
keeping archives under `~/.grok/trace-exports/`. Prune old files when done.

## Uninstall

```bash
# Global hook install:
./uninstall.sh

# Plugin install:
grok plugin uninstall auto-trace-export --confirm
```

## Development

```text
auto-trace-export/
  plugin.json
  .grok-plugin/plugin.json
  hooks/
    hooks.json                 # plugin registration (SessionEnd)
    export-trace-local.sh      # portable script
  install.sh                   # global ~/.grok/hooks install
  uninstall.sh
  README.md
  LICENSE
```

```bash
grok plugin validate .
```

## License

MIT
