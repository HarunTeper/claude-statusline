#!/usr/bin/env bash
set -euo pipefail

RAW_URL="https://raw.githubusercontent.com/HarunTeper/claude-statusline/main/statusline-command.sh"
DEST="$HOME/.claude/statusline-command.sh"
SETTINGS="$HOME/.claude/settings.json"

# Empty when piped (curl | bash) or run via process substitution, where
# BASH_SOURCE[0] is /dev/fd/N and no sibling files exist.
SRC=""
if [ -n "${BASH_SOURCE[0]:-}" ]; then
    src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"
    [ -n "$src_dir" ] && [ -f "$src_dir/statusline-command.sh" ] && SRC="$src_dir/statusline-command.sh"
fi

mkdir -p "$HOME/.claude"

if [ -n "$SRC" ]; then
    cp "$SRC" "$DEST"
    echo "Installed from local clone: $DEST"
else
    if ! command -v curl &>/dev/null; then
        echo "Error: curl is required to install remotely."
        echo "Run: git clone https://github.com/HarunTeper/claude-statusline && cd claude-statusline && bash install.sh"
        exit 1
    fi
    download=$(mktemp)
    if ! curl -fsSL "$RAW_URL" -o "$download"; then
        rm -f "$download"
        echo "Error: failed to download $RAW_URL"
        exit 1
    fi
    if ! head -n1 "$download" | grep -q '^#!'; then
        rm -f "$download"
        echo "Error: downloaded file does not look like statusline-command.sh"
        exit 1
    fi
    mv "$download" "$DEST"
    echo "Installed from $RAW_URL: $DEST"
fi

chmod 755 "$DEST"

# Patch settings.json
if [ ! -f "$SETTINGS" ]; then
    echo '{}' > "$SETTINGS"
fi

if command -v jq &>/dev/null; then
    tmp=$(mktemp)
    jq '.statusLine = {"type": "command", "command": "bash ~/.claude/statusline-command.sh"}' "$SETTINGS" > "$tmp"
    mv "$tmp" "$SETTINGS"
    echo "Updated: $SETTINGS"
else
    echo ""
    echo "Error: jq not found — install is incomplete."
    echo ""
    echo "jq is required by the statusline itself, not just by this installer."
    echo "Without it the statusline renders empty values (no model, no cost, no bars)."
    echo ""
    echo "  Debian/Ubuntu:  sudo apt-get install -y jq"
    echo "  macOS:          brew install jq"
    echo "  Fedora/RHEL:    sudo dnf install -y jq"
    echo "  Arch:           sudo pacman -S jq"
    echo ""
    echo "Then re-run this installer. To wire it up by hand instead, add to $SETTINGS:"
    echo '  "statusLine": {"type": "command", "command": "bash ~/.claude/statusline-command.sh"}'
    exit 1
fi

echo "Done. Restart Claude Code to see the statusline."
