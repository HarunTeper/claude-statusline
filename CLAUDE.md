# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A single Bash script (`statusline-command.sh`) that Claude Code runs as a statusline command. It reads a JSON payload from stdin (provided by Claude Code via the `statusLine.command` hook) and prints a colored, human-readable status line.

## Testing

There is no test suite. To manually test the script, pipe a sample JSON payload:

```bash
echo '{"model":{"display_name":"Sonnet 4.6"},"effort":{"level":"high"},"fast_mode":false,"context_window":{"context_window_size":200000,"used_percentage":19.3},"rate_limits":{"five_hour":{"used_percentage":13,"resets_at":1714000000},"seven_day":{"used_percentage":20,"resets_at":1714500000}},"cost":{"total_cost_usd":0.88},"workspace":{"current_dir":"."}}' | bash statusline-command.sh
```

The reasoning effort is per-session and comes from the payload's top-level
`effort.level` (`low`/`medium`/`high`/`xhigh`/`max`), which is absent when the
model has no effort parameter. Reading it from `~/.claude/settings.json`
instead would show every concurrent session the same global default. To test
the fallbacks, omit `effort` and set `"fast_mode":true`, or point `HOME` at a
directory whose `.claude/settings.json` has a `plan`/`fast` model suffix:

```bash
echo '{"model":{"display_name":"Opus 4.7"},"fast_mode":true,...}' | bash statusline-command.sh
```

## Architecture

The script is entirely self-contained in `statusline-command.sh`:

1. **Input** — reads the full JSON from stdin into `$input` via `cat`
2. **Parsing** — extracts fields with `jq` (model, effort, context window, rate limits, cost, workspace dir)
3. **Effort/mode resolution** — prefers the per-session `effort.level`, then `fast_mode`, both from the payload; only if neither is present does it read `~/.claude/settings.json` to detect `plan`/`fast` model suffixes, which are global model config (e.g. `opusplan`) with no per-session equivalent. The global `effortLevel` setting is deliberately not consulted — it is the default for new sessions, so using it makes every concurrent session display the same stale value
4. **Git branch** — runs `git rev-parse` against `workspace.current_dir` using `GIT_OPTIONAL_LOCKS=0` to avoid lock contention
5. **`make_bar PCT LABEL`** — renders a 10-cell block/░ bar with green/yellow/red coloring at 50%/80% thresholds
6. **`format_resets_at UNIX_TIMESTAMP`** — formats a reset time as `HH:MM (NhNNm)` countdown; when the reset is a day or more away (e.g. the 7-day limit) it prefixes the weekday and uses a `NdNh` countdown (e.g. `Sat 22:14 (3d8h)`). Weekday is forced to English via `LC_ALL=C`. Cross-platform (GNU `date -d` with BSD `date -r` fallback)
7. **Output** — assembles ANSI-colored segments and writes with `printf '%b'`

## Keeping docs in sync

When changing the script's output format or adding new fields, update `README.md` — specifically the example output line, the bullet descriptions under "What it shows", and regenerate `screenshot.png` (see below).

## Regenerating screenshot.png

`screenshot.png` is a terminal-style PNG rendered with Python/Pillow. To update it after changing the output format, run the inline Python script that was used to generate it originally (renders fixed segments with ANSI colors onto a dark background using DejaVuSansMono). The image is embedded in `README.md` and committed to the repo so it renders on GitHub.

## install.sh

`install.sh` puts `statusline-command.sh` in `~/.claude/` and patches `~/.claude/settings.json` using `jq`. It works both from a clone (copies the sibling file) and when run remotely via `bash <(curl …)` or `curl … | bash`, where no sibling file exists and it downloads the script from `main` instead. When adding new configuration fields to the statusline, update `install.sh` if any settings need to change as part of installation.

## Installation (for reference)

Run `install.sh` or copy the script to `~/.claude/statusline-command.sh` and add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline-command.sh"
  }
}
```

## Dependencies

- `jq` — JSON parsing
- `git` — branch detection
- `awk` — floating-point arithmetic (cost formatting, context token math)
- `date` — GNU (`-d @TS`) or BSD (`-r TS`) timestamp formatting
