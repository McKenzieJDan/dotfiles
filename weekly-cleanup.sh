#!/bin/zsh
# Weekly disk cleanup. Safe to re-run. Runs via LaunchAgent io.mckenz.weekly-cleanup.
# Manual run:    ./weekly-cleanup.sh (prints to the terminal)
# Manual launchd trigger: launchctl start io.mckenz.weekly-cleanup
# Log:           ~/Library/Logs/weekly-cleanup.log (scheduled runs only)
# cleanup.sh runs this script first, then adds the steps that need a person.

set -u
setopt NULL_GLOB  # unmatched globs expand to nothing instead of erroring

LOG="$HOME/Library/Logs/weekly-cleanup.log"
mkdir -p "$(dirname "$LOG")"
# A scheduled run has no terminal, so it writes the log. A manual run prints.
[ -t 1 ] || exec >>"$LOG" 2>&1

echo "===== $(date '+%Y-%m-%d %H:%M:%S') start ====="
BEFORE_KB=$(df -k /System/Volumes/Data | awk 'NR==2 {print $4}')

step() { echo "--- $1 ---"; }

# --- Package manager caches ---
if command -v brew >/dev/null; then
  step "brew cleanup --prune=all"
  brew cleanup --prune=all || echo "(brew cleanup failed)"
fi

if command -v npm >/dev/null; then
  step "npm cache clean --force"
  npm cache clean --force || echo "(npm cache clean failed)"
fi

# npx keeps each package it has run, and npm cache clean does not remove them.
# A running npx process loads files from there, so skip while one is alive.
if [ -d "$HOME/.npm/_npx" ] && ! pgrep -f "$HOME/.npm/_npx" >/dev/null; then
  step "rm npx package cache"
  rm -rf "$HOME/.npm/_npx" || echo "(rm npx cache failed)"
fi

if command -v uv >/dev/null; then
  step "uv cache prune"
  # A running uv process holds the cache lock. Stop after 30s, not the default 300s.
  UV_LOCK_TIMEOUT=30 uv cache prune || echo "(uv cache prune failed)"
fi

if command -v mise >/dev/null; then
  step "mise prune"
  # Removes the tool versions that no mise config asks for.
  mise prune --yes || echo "(mise prune failed)"
fi

if command -v go >/dev/null; then
  step "go clean -cache -testcache"
  # NOTE: not clearing -modcache (shared by all Go projects, expensive to rebuild).
  go clean -cache -testcache || echo "(go clean failed)"
fi

# --- Cache dirs that regenerate on demand ---
step "rm app/MCP runtime caches"
rm -rf \
  "$HOME/Library/Caches/restic" \
  "$HOME/.cache/chrome-devtools-mcp" \
  "$HOME/.cache/codex-runtimes" \
  2>/dev/null || true

# --- Stremio streaming cache ---
STREMIO_CACHE="$HOME/Library/Application Support/stremio-server/stremio-cache"
if [ -d "$STREMIO_CACHE" ]; then
  step "rm stremio-cache"
  rm -rf "$STREMIO_CACHE" 2>/dev/null || true
fi

# --- Trash (only items older than 30 days, so recent deletes stay recoverable) ---
step "empty Trash (>30 days old)"
find "$HOME/.Trash" -mindepth 1 -maxdepth 1 -mtime +30 -exec rm -rf {} + 2>/dev/null || true

# --- Report ---
AFTER_KB=$(df -k /System/Volumes/Data | awk 'NR==2 {print $4}')
FREED_MB=$(( (AFTER_KB - BEFORE_KB) / 1024 ))
AVAIL_GB=$(( AFTER_KB / 1024 / 1024 ))
echo "Freed ~${FREED_MB} MB. Now ${AVAIL_GB} GB available on data volume."
echo "===== $(date '+%Y-%m-%d %H:%M:%S') done ====="
echo
