# Dotfiles Sync Skill

Manages Berni's personal Omarchy dotfiles repo.

**Repo:** `~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles`
**Remote:** `https://github.com/bernixtersuper/Darkpuccin-Omarchy-Dotfiles`

> **Omarchy 4.x.** Hyprland is configured in Lua (`hypr/*.lua`). The bar and notifications
> are the **Omarchy shell** (Quickshell), not Waybar/Walker/Mako/Swayosd — those are gone.
> Themes are `colors.toml` + generated per-app files, not hand-edited `waybar.css`/
> `walker.css`/`mako.ini`. If anything below looks like it's describing the old stack,
> verify against the live repo before trusting it — Omarchy has changed shape before.

## Repo Structure

Mirrors the home directory layout 1:1, plus a couple of system paths:

```
~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles/
├── .config/                  # mirrors ~/.config/
│   ├── hypr/                 # bindings.lua, looknfeel.lua, scripts/, shaders/, ...
│   └── omarchy/
│       ├── themes/           # hatsune-miku, neon-blade-runner, catppuccin-dark,
│       │                     #   golden-exposure -- each a colors.toml + generated
│       │                     #   per-app files (hyprland.lua, btop.theme, icons.theme,
│       │                     #   neovim.lua, vscode.json, preview.png, backgrounds/)
│       └── plugins/          # berni.* Omarchy shell bar plugins
├── .local/
│   ├── bin/                  # personal scripts (claude-uri, parse-to-md, ...)
│   └── share/
│       ├── fonts/            # CaskaydiaMono, Yu Mincho
│       └── omarchy/
│           ├── bin/                      # omarchy bin patches, not yet upstream
│           └── default/hypr/toggles/      # matching Lua toggle configs
├── .claude/                  # skills, settings (not credentials -- see below)
├── Music/
├── etc/                      # -> /etc/ (ThinkPad E14 Gen 7-specific)
├── keyd/                     # -> /etc/keyd/ (needs sudo, see below)
├── zen/                      # -> active Zen browser profile (see below)
├── packages/                 # generated: pacman-explicit.txt, aur.txt
├── .bashrc, .bash_profile
├── sync.sh                   # live -> repo
├── install.sh                # repo -> live
└── README.md                 # kept accurate; prefer it over this file if they conflict
```

`.stow-local-ignore` is a leftover from a pre-`sync.sh`/`install.sh` GNU Stow setup —
ignore it, nothing here uses Stow anymore.

## Key Scripts

### `sync.sh` — live → repo

Only touches files git already tracks; **never adds new ones, never writes to live**.
Blocks known secret paths (`~/.claude/.credentials.json`, `~/.claude.json`,
`.claude/history.jsonl`, Zen profile DBs, `/var/lib/iwd/*.8021x`) via an explicit guard
even if one somehow gets tracked.

```bash
cd ~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles
./sync.sh --dry-run     # show changes, write nothing
./sync.sh                # sync
./sync.sh --commit       # sync + auto-commit
VERBOSE=1 ./sync.sh      # itemize every tracked file missing on this machine
```

Regenerates `packages/pacman-explicit.txt` and `packages/aur.txt` from the installed
package list every run. Tracked files absent on the current machine are reported and
skipped — never auto-untracked, since for those the repo is the only remaining copy.

To push after syncing: `git -C ~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles push`.

### `install.sh` — repo → live

Installs tracked files onto a machine. Prompts per section; overwritten live files get
backed up first.

```bash
./install.sh                            # interactive
./install.sh --new-machine               # skips monitors.lua (hardware-specific)
./install.sh --skip .config/hypr/monitors.lua
./install.sh --dry-run                   # preview only
```

`etc/` and `keyd/` write outside `$HOME` and need `sudo` — run from a real terminal, and
expect separate prompts for those sections.

### Per-machine skip lists (`hosts/`)

Two machines share this repo: the **ThinkPad** (laptop) and the **ASUS desktop**. Both
have hostname `berni`, so `hosts/lib.sh` picks the profile by hardware: DMI says ThinkPad
→ `thinkpad`, otherwise `desktop` (override with `DOTFILES_HOST=<name>`).

`hosts/<profile>.skip` lists repo paths that machine **never syncs in either direction**:
`sync.sh` won't copy them into the repo and `install.sh` won't overwrite them. Format:
one path per line, `#` comments, globs (`.config/cliamp/playlists/*`) and directories
with a trailing slash (`etc/`). Both scripts print the detected profile.

- `desktop.skip`: monitors.lua, git config, Claude settings.json + marketplace
  timestamps, cliamp playlists, nvim lazy-lock, `etc/` (ThinkPad hardware), `packages/`
- `thinkpad.skip`: empty — the shared configs are authored there

To keep a file machine-local, add its repo path to that machine's `.skip` file.

## Common Tasks

### Sync live configs to the repo, commit, and push

```bash
cd ~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles
./sync.sh
git status --short   # review before committing anything sync.sh didn't already touch
git add -A
git commit -m "..."
git push
```

### Add a new config file that isn't tracked yet

`sync.sh` only *updates* files git already tracks — a brand new file needs to be added
to the repo once, by hand, before `sync.sh` will maintain it:

```bash
mkdir -p ~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles/.config/foo
cp ~/.config/foo/bar.conf ~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles/.config/foo/bar.conf
cd ~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles && git add .config/foo/bar.conf
```

After that, `sync.sh` picks it up like any other tracked file.

### Add an omarchy bin patch (a script not yet merged upstream)

Scripts go in `.local/share/omarchy/bin/` in the repo; a matching Lua toggle config (if
any) goes in `.local/share/omarchy/default/hypr/toggles/`. Current example:
`omarchy-hyprland-window-condensed-toggle` (condensed mode: no gaps, borders hidden on
single-window workspaces) with its toggle at
`.local/share/omarchy/default/hypr/toggles/window-condensed.lua`.

```bash
chmod +x ~/Desktop/Dev/Darkpuccin-Omarchy-Dotfiles/.local/share/omarchy/bin/<script-name>
```

`install.sh` marks every bin-patch script executable automatically when deploying.

### Apply dotfiles to a fresh machine

```bash
git clone https://github.com/bernixtersuper/Darkpuccin-Omarchy-Dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --new-machine
omarchy theme set "Catppuccin Dark"
```

Then: write a fresh `~/.config/hypr/monitors.lua` for that machine's actual monitors
(skipped by `--new-machine`); for keyd and Zen, see below.

## Theming

Omarchy 4's theme format: a theme is `colors.toml` (accent, selection, muted,
background, foreground, the ANSI 16, `mode`) plus a handful of files Omarchy *generates*
from it via templates in `/usr/share/omarchy/default/themed/` — `hyprland.lua`,
`btop.theme`, `icons.theme`, `neovim.lua`, `vscode.json`. **Do not hand-edit per-app
theme files** (there is no `waybar.css`/`walker.css`/`mako.ini`/`swayosd.css` anymore —
Omarchy 4 doesn't read them). To recolor a theme: edit `colors.toml`, then
`omarchy theme set <name>` to regenerate and apply everything else. See the `omarchy`
skill's `theming.md` for the full template/override mechanics.

Current themes: Hatsune Miku (teal/cyan), Neon Blade Runner (hot pink/magenta),
Catppuccin Dark (Mocha, darker twist), Golden Exposure (warm amber/gold).

## keyd

`keyd/` in the repo mirrors `/etc/keyd/` and needs manual, sudo'd setup on a new machine
(not handled by `install.sh`'s normal flow, though it does prompt for this section):

```bash
sudo cp keyd/keyboard.conf /etc/keyd/keyboard.conf && sudo keyd reload
sudo cp keyd/thinkpad.conf /etc/keyd/thinkpad.conf && sudo keyd reload   # ThinkPad only
```

- `keyboard.conf` — CapsLock-as-nav-modifier layer (Caps+HJKL = arrows, Caps+[/] = Home/End, etc.)
- `thinkpad.conf` — ThinkPad media-button remapping (`17aa:5054`)

## Zen browser

`zen/` installs into the *active* Zen profile
(`~/.config/zen/<random>.Default (release)/`); the profile directory name is random per
machine, so `install.sh` resolves it at runtime — launch Zen once first to create a
profile, then run `install.sh` and answer yes at the Zen prompt. Restart Zen afterward so
`user.js` is picked up.

Only `user.js`, `zen-themes.json`, `zen-keyboard-shortcuts.json`, `containers.json`,
`search.json.mozlz4`, and `chrome/` (hand-written CSS) travel. The live profile itself is
gitignored (passwords, cookies, keys) — bookmarks, extensions, and open tabs are **not**
in this repo; use Zen Sync for those.

## Never commit

`~/.claude/.credentials.json`, `~/.claude.json`, `.claude/history.jsonl`, Zen profile
DBs, `/var/lib/iwd/*.8021x` — gitignored **and** blocked by `sync.sh`'s guard. If asked
to commit one of these explicitly, warn first.

## Screen rotation

A bare `hyprctl keyword monitor`/equivalent resets a monitor's position and scale.
`hypr/bindings.lua`'s `set_transform()` helper reads current geometry via
`hl.get_monitor()` and re-applies it alongside the new transform, so rotating doesn't
lose position/scale. This replaced the pre-4.0 `scripts/set-monitor-transform.sh` and
`scripts/fix-monitors-on-resume.sh` (Omarchy 4 restores monitor state on resume itself).
