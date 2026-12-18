#!/bin/zsh
set -euo pipefail
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

log() { printf "\n[%s] %s\n" "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

# Every step continues on failure. One broken formula must not stop the
# macOS updates below.
log "Homebrew: update taps"
brew update || log "Homebrew: update failed, continuing"

log "Homebrew: upgrade formulae"
brew upgrade || log "Homebrew: upgrade failed, continuing"

log "Homebrew: upgrade casks (apps like Chrome)"
# --greedy updates casks that auto-update themselves too
brew upgrade --cask --greedy || true

log "Homebrew: cleanup and autoremove"
brew cleanup -s || true
brew autoremove -v || true

log "Grok CLI: update"
# The Grok CLI comes from xAI's installer, not Homebrew. The Grok Bot app is a cask and updates above.
if [[ -x "$HOME/.grok/bin/grok" ]]; then
  "$HOME/.grok/bin/grok" update || log "Grok CLI: update failed, continuing"
fi

log "pipx: upgrade tools"
pipx upgrade-all || log "pipx: upgrade failed, continuing"

log "uv: upgrade tools"
uv tool upgrade --all || log "uv: upgrade failed, continuing"

log "Rust: update toolchains"
# rustup is keg-only, so it is not in /opt/homebrew/bin.
rustup="$(brew --prefix rustup)/bin/rustup"
if ! "$rustup" update; then
  log "Rust: update failed, continuing"
  # A failed download can leave the stable toolchain with no binaries. Reinstall it if rustc does not run.
  if ! "$rustup" run stable rustc --version >/dev/null 2>&1; then
    log "Rust: the stable toolchain is broken, reinstalling it"
    { "$rustup" toolchain uninstall stable && "$rustup" toolchain install stable --profile default; } || log "Rust: reinstall failed, continuing"
  fi
fi

if [[ "${SKIP_MACOS:-}" = "1" ]]; then
  log "Skipping macOS software updates (SKIP_MACOS=1)"
else
  log "macOS: checking & installing software updates (you may be prompted for sudo)"
  if [[ $EUID -ne 0 ]]; then sudo -v; fi
  # Install all available updates; may require restart if necessary
  sudo /usr/sbin/softwareupdate -i -a || true
fi

log "Done."
