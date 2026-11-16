# holman does dotfiles

Your dotfiles are how you personalize your system. These are mine.

I was a little tired of having long alias files and everything strewn about
(which is extremely common on other dotfiles projects, too). That led to this
project being much more topic-centric. I realized I could split a lot of things
up into the main areas I used (Ruby, git, system libraries, and so on), so I
structured the project accordingly.

If you're interested in the philosophy behind why projects like these are
awesome, you might want to [read my post on the
subject](http://zachholman.com/2010/08/dotfiles-are-meant-to-be-forked/).

## topical

Everything's built around topic areas. If you're adding a new area to your
forked dotfiles — say, "Java" — you can simply add a `java` directory and put
files in there. Anything with an extension of `.zsh` will get automatically
included into your shell. Home-directory files live under `home/` and get
symlinked into `$HOME` when you run `script/bootstrap`.

## what's inside

A lot of stuff. Seriously, a lot of stuff. Check them out in the file browser
above and see what components may mesh up with you.
[Fork it](https://github.com/holman/dotfiles/fork), remove what you don't
use, and build on what you do use.

## components

There's a few special files in the hierarchy.

- **bin/**: Anything in `bin/` will get added to your `$PATH` and be made
  available everywhere.
- **topic/\*.zsh**: Any files ending in `.zsh` get loaded into your
  environment.
- **topic/path.zsh**: Any file named `path.zsh` is loaded first and is
  expected to setup `$PATH` or similar.
- **topic/completion.zsh**: Any file named `completion.zsh` is loaded
  last and is expected to setup autocomplete.
- **topic/install.sh**: Any file named `install.sh` is executed when you run `script/install`. To avoid being loaded automatically, its extension is `.sh`, not `.zsh`.
- **home/*.symlink**: Files directly under `home/` become top-level dotfiles in
  `$HOME`. For example, `home/zshrc.symlink` becomes `~/.zshrc`.
- **home/<name>/**\*: Nested files under `home/` preserve their relative path
  under `$HOME`, with the first path segment mapped to a dot-directory. For
  example, `home/codex/AGENTS.md.symlink` becomes `~/.codex/AGENTS.md`, and
  `home/claude/CLAUDE.md.symlink` becomes `~/.claude/CLAUDE.md`.

## install

Run this:

```sh
git clone https://github.com/holman/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
script/bootstrap
```

This will symlink the appropriate files in `.dotfiles` to your home directory.
Everything is configured and tweaked within `~/.dotfiles`.

The main file you'll want to change right off the bat is `home/zshrc.symlink`,
which sets up a few paths that'll be different on your particular machine.

`dot` is a simple script that installs some dependencies, sets sane macOS
defaults, and so on. Tweak this script, and occasionally run `dot` from
time to time to keep your environment fresh and up-to-date. You can find
this script in `bin/`.

## managing multiple environments

This dotfiles setup supports managing multiple environments (e.g., work and personal) using local configuration files. The shared configurations live in the repository, while environment-specific settings stay local and are never committed.

### setup

After running `script/bootstrap`, run the interactive setup script:

```sh
script/setup-local
```

This will prompt you for your environment type and create/update local configuration files with marked sections.

### local configuration files

Two local files are managed:

1. **`~/.localrc`** - Environment variables and shell-specific settings
2. **`~/.gitconfig.local`** - Git user settings (email, signing key, etc.)

These files are excluded from git (see `.gitignore`) and contain marked sections that can be safely updated by `script/setup-local`.

### marker-based sections

Local files use delimited sections that allow automated updates while preserving manual additions:

```bash
# ~/.localrc
# ===== DOTFILES LOCAL SECTION =====
# Content managed by script/setup-local - DO NOT EDIT MANUALLY
export WORK_EMAIL="merlin@env-team.org"
# ===================================

# Your manual additions below - SAFE from script updates
export PATH="$HOME/custom/bin:$PATH"
```

```ini
# ~/.gitconfig.local
# === DOTFILES LOCAL SECTION ===
# Content managed by script/setup-local - DO NOT EDIT MANUALLY
[user]
  email = merlin@env-team.org
# ==============================

# Your manual git config below - SAFE from script updates
[github]
  user = merlinwork
```

### what goes where

- **Shared (in repo)**: Aliases, functions, editor configs, shell preferences, tool configurations
- **Local (on machine)**: Email addresses, API keys, work-specific paths, personal tooling, environment variables

### safe updates

You can re-run `script/setup-local` at any time to update the managed sections. Any content you add outside the marked sections will be preserved.

### switching environments

To switch between work and personal setups:

1. Re-run `script/setup-local` and choose the different environment
2. The marked sections will be updated with new values
3. Your manual additions outside the markers remain intact

## macos preferences

UI and system tweaks live in `macos/`, applied by `macos/set-defaults.sh` (which
`bin/dot` runs on every invocation).

- **`macos/set-defaults.sh`** -- preference keys, written by hand. Each captured
  line records the `defaults read` that produced it, so refreshing the set after
  changing a setting is copy-paste rather than re-derivation.
- **`macos/dock.txt`** -- the Dock arrangement, one application name per line,
  in order. Apple's seeded defaults (Mail, Messages, Maps, Photos, App Store,
  and the rest) are left out on purpose, which is what removes them.
- **`macos/set-dock.sh`** -- applies `dock.txt`.
- **`macos/prefs/`** -- values too structured for a `defaults write` line, kept
  as plists and applied with `defaults import`.

`set-dock.sh` **runs once per machine**. Rewriting the Dock wholesale would
erase hand-made edits, so a marker key records that the arrangement has already
been applied and later runs do nothing:

```sh
macos/set-dock.sh -n          # dry run: what resolves, what is skipped
macos/set-dock.sh -f          # force, ignoring the marker
defaults write com.dotfiles.dock arranged -bool false   # re-arm for next run
```

Applications that are not installed are skipped with a message, so a machine
with a different app set still gets everything it can. An untouched copy of the
Dock is saved to `~/Library/Preferences/com.apple.dock.plist.pre-dotfiles` on
first apply.

Not everything can be moved this way, and the script says so rather than
pretending: TCC permissions (Accessibility, Screen Recording, Full Disk
Access), Control Center tile layout, login items, wallpaper and display layout,
per-app window positions, and any Dock entry that is a Safari "Add to Dock" web
app. `~/Library/Preferences` holds 600+ plists; only the handful of keys this
machine actually deviates on are captured, because a wholesale dump is mostly
system noise and would carry app session state into git.

## bugs

I want this to work for everyone; that means when you clone it down it should
work for you even though you may not have `rbenv` installed, for example. That
said, I do use this as _my_ dotfiles, so there's a good chance I may break
something if I forget to make a check for a dependency.

If you're brand-new to the project and run into any blockers, please
[open an issue](https://github.com/holman/dotfiles/issues) on this repository
and I'd love to get it fixed for you!

## thanks

I forked [Ryan Bates](http://github.com/ryanb)' excellent
[dotfiles](http://github.com/ryanb/dotfiles) for a couple years before the
weight of my changes and tweaks inspired me to finally roll my own. But Ryan's
dotfiles were an easy way to get into bash customization, and then to jump ship
to zsh a bit later. A decent amount of the code in these dotfiles stem or are
inspired from Ryan's original project.
