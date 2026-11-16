#!/bin/sh
#
# Arrange the macOS Dock from macos/dock.txt.
#
# Runs ONCE per machine. Re-writing the Dock wholesale would erase any edit
# made by hand afterwards, so a marker key records that the arrangement has
# already been applied here and every later run is a no-op.
#
#   defaults write com.dotfiles.dock arranged -bool false    # re-arm
#
# Usage:
#   set-dock.sh        apply, unless this machine already has it applied
#   set-dock.sh -n     dry run: report what resolves and what is skipped
#   set-dock.sh -f     force, ignoring the marker
#
# Only the persistent-apps array is replaced; tilesize, hot corners and every
# other com.apple.dock key are left exactly as found. persistent-others (the
# Downloads stack) is deliberately untouched -- Apple seeds it on any fresh
# install, and a captured path there would point at this machine's home dir.
#
# Verified against macOS 26.7.1.

set -u

DOT_DIR=$(cd "$(dirname "$0")" && pwd)
DOCK_SRC="$DOT_DIR/dock.txt"
DOMAIN=com.apple.dock
MARKER_DOMAIN=com.dotfiles.dock

case "${1:-}" in
  -n) DRY=1; FORCE=0 ;;
  -f) DRY=0; FORCE=1 ;;
  '') DRY=0; FORCE=0 ;;
  *)  echo "usage: set-dock.sh [-n] [-f]" >&2; exit 2 ;;
esac

# Candidate application directories, most specific first. This scan is what
# makes skip-if-missing possible without Spotlight: `mdfind` costs ~100ms per
# query, can be empty on a machine still building its index, and does not
# index ~/Applications -- which is where Safari's "Add to Dock" web apps live.
# A plain `ls -d` check costs ~0.2ms and finds them all, including Safari via
# the /Applications/Safari.app synthetic alias.
APP_DIRS="/Applications
/System/Applications
/System/Applications/Utilities
$HOME/Applications"

resolve_app() {
  for dir in $APP_DIRS; do
    if [ -e "$dir/$1.app" ]; then
      printf '%s/%s.app' "$dir" "$1"
      return 0
    fi
  done
  return 1
}

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

url_path() {
  # The Dock stores file URLs with spaces percent-encoded (verified: the real
  # entry for "ego lite" reads file:///Applications/ego%20lite.app/).
  printf '%s' "$1" | sed 's/ /%20/g'
}

# ---------------------------------------------------------------------------
# Read the arrangement and resolve every entry.
# ---------------------------------------------------------------------------
[ -f "$DOCK_SRC" ] || { echo "set-dock: missing $DOCK_SRC" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# ---------------------------------------------------------------------------
# Pass 1: resolve every requested name, skip what is not installed.
# ---------------------------------------------------------------------------
: > "$tmp/skipped"
count=0

while IFS= read -r raw || [ -n "$raw" ]; do
  name=$(printf '%s' "$raw" | sed 's/[[:space:]]*$//')

  case "$name" in
    '' | \#*) continue ;;
  esac

  path=$(resolve_app "$name")
  if [ -z "$path" ]; then
    printf '%s\n' "$name" >> "$tmp/skipped"
    continue
  fi

  bundle=$(defaults read "$path/Contents/Info" CFBundleIdentifier 2>/dev/null || echo '')

  # Entries mirror what the Dock writes itself, minus the `book` blob and the
  # file dates: both are machine-specific file references, worthless to carry
  # across machines and rebuilt by the Dock on its own.
  printf '{"GUID":%s,"tile-type":"file-tile","tile-data":{"bundle-identifier":"%s","file-data":{"_CFURLString":"file://%s/","_CFURLStringType":15},"file-label":"%s","file-type":41,"dock-extra":0,"is-beta":0}}' \
    "$((count + 1))" \
    "$(json_escape "$bundle")" \
    "$(url_path "$path")" \
    "$(json_escape "$name")" > "$tmp/$count"

  count=$((count + 1))
done < "$DOCK_SRC"

skipped_count=$( [ -s "$tmp/skipped" ] && wc -l < "$tmp/skipped" | sed 's/ //g' || echo 0 )

echo "  dock: $count item(s) resolved, $skipped_count skipped."
if [ "$skipped_count" != 0 ]; then
  sed 's/^/      not installed: /' "$tmp/skipped"
fi

if [ "$DRY" = 1 ]; then
  echo "  (dry run -- nothing written)"
  exit 0
fi

# ---------------------------------------------------------------------------
# The gate lives here, after the dry run: reporting resolution never writes,
# so refusing to report it would make `-n` useless once the marker is set.
# ---------------------------------------------------------------------------
applied=$(defaults read "$MARKER_DOMAIN" arranged 2>/dev/null || echo 0)
if [ "$FORCE" != 1 ] && [ "$applied" = "1" ]; then
  echo "  dock: already arranged on this machine, leaving your edits alone."
  echo "  to re-apply:  defaults write $MARKER_DOMAIN arranged -bool false"
  exit 0
fi

if [ "$count" = 0 ]; then
  echo "  dock: nothing resolved, leaving the Dock alone." >&2
  exit 0
fi

# ---------------------------------------------------------------------------
# Pass 2: replace persistent-apps in a copy of the live domain, import it back.
#
# export -> plutil -replace (blank the array) -> plutil -insert per entry ->
# import. Editing a copy and using `defaults import` is required because
# cfprefsd caches the real file; writing the plist directly would be ignored.
# ---------------------------------------------------------------------------
live="$HOME/Library/Preferences/$DOMAIN.plist"

if ! defaults export "$DOMAIN" "$tmp/domain.plist" 2>/dev/null; then
  plutil -create xml1 "$tmp/domain.plist" || exit 1
fi

# `-replace` creates the key when absent, which is the fresh-account case
# where the domain exists but has no persistent-apps yet.
plutil -replace persistent-apps -xml '<array/>' "$tmp/domain.plist" || exit 1

i=0
while [ "$i" -lt "$count" ]; do
  plutil -insert "persistent-apps.$i" -json "$(cat "$tmp/$i")" "$tmp/domain.plist" || exit 1
  i=$((i + 1))
done

if [ -f "$live" ] && [ ! -f "$live.pre-dotfiles" ]; then
  # Write the backup once. Re-applying with -f must not overwrite it with the
  # already-arranged Dock, which would destroy the original it exists to save.
  cp -p "$live" "$live.pre-dotfiles"
  echo "  dock: original arrangement saved to $live.pre-dotfiles"
fi

plutil -convert binary1 -o "$tmp/final.plist" "$tmp/domain.plist" || exit 1
defaults import "$DOMAIN" "$tmp/final.plist" || exit 1
defaults write "$MARKER_DOMAIN" arranged -bool true

killall Dock 2>/dev/null || true
echo "  dock: arranged $count items. Icons may read generic for a moment while LaunchServices re-caches them."
