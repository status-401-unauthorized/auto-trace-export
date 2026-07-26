# auto-trace-export

Grok plugin: on **SessionEnd**, automatically export a **local** session trace archive.

After you quit a Grok session, this runs:

```bash
grok trace --local <SESSION_ID>
```

Archives land in:

```text
~/.grok/trace-exports/<session-id>.tar.gz
```

Works on **Linux**, **Linux via WSL2**, and **macOS**.

## Install

Requires [Grok](https://grok.x.ai/) CLI with `grok` on your `PATH` (or `~/.grok/bin/grok`).

```bash
# From GitHub (after this repo is published)
grok plugin install status-401-unauthorized/auto-trace-export --trust
```

Or from a local clone:

```bash
git clone https://github.com/status-401-unauthorized/auto-trace-export.git
grok plugin install ./auto-trace-export --trust
# or absolute path:
# grok plugin install /path/to/auto-trace-export --trust
```

`--trust` is required so the plugin’s hooks can run. Plugins are off until enabled if your install does not enable them automatically:

```bash
grok plugin enable auto-trace-export
```

Reload plugins in the TUI (`r` in the Plugins tab) or start a new session.

### Verify

```bash
grok plugin details auto-trace-export
grok inspect
```

You should see a `SessionEnd` hook from this plugin.

## What it does

1. Fires on the Grok `SessionEnd` lifecycle event.
2. Reads the session id from `GROK_SESSION_ID` (or the event JSON on stdin).
3. Detaches (`nohup` when available) and runs `grok trace --local <id>` so export can finish past Grok’s ~10s session-flush grace on exit.
4. Appends status lines to a log file (see below).

## Logs

| When installed as | Log path |
|-------------------|----------|
| Plugin (preferred) | `$GROK_PLUGIN_DATA/auto-trace-export.log` |
| Fallback | `~/.grok/logs/auto-trace-export.log` |

```bash
# After a session ends:
tail -f "${GROK_HOME:-$HOME/.grok}/logs/auto-trace-export.log"
ls -lt ~/.grok/trace-exports | head
```

## Privacy

The archive is a **full session dump** (conversation, tool calls, related session files). Only install this if you are comfortable keeping those archives under `~/.grok/trace-exports/`. Prune old archives when you no longer need them.

## Uninstall

```bash
grok plugin uninstall auto-trace-export --confirm
```

## Development

Layout:

```text
auto-trace-export/
  plugin.json
  .grok-plugin/plugin.json
  hooks/
    hooks.json
    export-trace-local.sh
  README.md
  LICENSE
```

Validate:

```bash
grok plugin validate .
```

Tag a release from the manifest version:

```bash
grok plugin tag . --push   # when you intend to publish a tag
```

## License

MIT
