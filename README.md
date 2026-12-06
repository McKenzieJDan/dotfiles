# My Dotfiles

My macOS setup. `Brewfile` installs my apps, CLI tools and VS Code extensions. `install.sh` symlinks the configs in `.config/` and the scripts in `bin/`, installs my pipx tools, applies macOS settings and registers a weekly cleanup job. Homebrew supplies the tool versions outside a project and mise supplies the versions a project pins, so no other version manager is installed. Git signs commits through the 1Password SSH agent. Backrest needs manual setup, see `.config/backrest/README.md`.

## Setup

New Mac:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/McKenzieJDan/dotfiles/master/bootstrap.sh)"
```

This installs Homebrew, clones the repo to `~/git/dotfiles` and runs `install.sh`.

Existing clone: `./install.sh`. Safe to re-run.

Then unlock the 1Password SSH agent for commit signing.

## Key Bindings

Cmd + Alt + Ctrl + ... Full list in `.config/skhd/skhdrc`.

- `Arrow Keys`: focus window
- `Shift + Arrow Keys`: swap window
- `Shift + 1-9`: move window to space
- `F`: fullscreen
- `S`: float
- `Return`: Rex

## Maintenance

- `update-everything`: update everything
- `./cleanup.sh`: interactive cleanup

## Weekly cleanup

Runs `weekly-cleanup.sh` Sundays at 03:15, or at next wake. Clears the brew, npm, npx, uv and go caches, the MCP, Stremio and restic caches, mise tool versions that no project needs, and Trash older than 30 days. `./cleanup.sh` runs the same steps first.

```bash
./weekly-cleanup.sh                              # run now, prints to the terminal
tail -50 ~/Library/Logs/weekly-cleanup.log       # check the scheduled runs
launchctl unload ~/Library/LaunchAgents/io.mckenz.weekly-cleanup.plist  # disable
```
