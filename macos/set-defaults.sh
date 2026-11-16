#!/bin/sh
# shellcheck disable=SC1112
#
# SC1112 wants unicode quotes "deleted and retyped". In the smart-quote lines
# below the unicode characters are the payload, not a typo, so the warning is
# disabled file-wide rather than sprinkled per line.
#
# Sets reasonable macOS defaults.
#
# Or, in other words, set shit how I like in macOS.
#
# The original idea (and a couple settings) were grabbed from:
#   https://github.com/mathiasbynens/dotfiles/blob/master/.macos
#
# Run ./set-defaults.sh and you'll be good to go.

DOT_DIR=$(cd "$(dirname "$0")" && pwd)

# Disable press-and-hold for keys in favor of key repeat.
defaults write -g ApplePressAndHoldEnabled -bool false

# Use AirDrop over every interface. srsly this should be a default.
defaults write com.apple.NetworkBrowser BrowseAllInterfaces 1

# Always open everything in Finder's list view. This is important.
defaults write com.apple.Finder FXPreferredViewStyle Nlsv

# Show the ~/Library folder.
chflags nohidden ~/Library

# Set a really fast key repeat.
defaults write NSGlobalDomain KeyRepeat -int 1

# Set the Finder prefs for showing a few different volumes on the Desktop.
defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
defaults write com.apple.finder ShowRemovableMediaOnDesktop -bool true

# Run the screensaver if we're in the bottom-left hot corner.
defaults write com.apple.dock wvous-bl-corner -int 5
defaults write com.apple.dock wvous-bl-modifier -int 0

# Hide Safari's bookmark bar.
# NOTE: Safari is sandboxed -- its preferences live in
# ~/Library/Containers/com.apple.Safari/Data/Library/Preferences/com.apple.Safari.
# Writing to a domain literally named `com.apple.Safari.plist` (as this file
# used to) creates a stray ~/Library/Preferences/com.apple.Safari.plist that
# Safari never reads, so those settings silently did nothing.
# `defaults` maps the bare `com.apple.Safari` domain into the container.
defaults write com.apple.Safari ShowFavoritesBar -bool false

# Set up Safari for development.
defaults write com.apple.Safari.SandboxBroker ShowDevelopMenu -bool true
defaults write com.apple.Safari IncludeDevelopMenu -bool true
defaults write com.apple.Safari WebKitDeveloperExtrasEnabledPreferenceKey -bool true
defaults write com.apple.Safari "com.apple.Safari.ContentPageGroupIdentifier.WebKit2DeveloperExtrasEnabled" -bool true
defaults write NSGlobalDomain WebKitDeveloperExtras -bool true

# ---------------------------------------------------------------------------
# Captured from this machine, 2026-11-16 (macOS 26.7.1).
#
# Each line records the `defaults read` it came from, so refreshing the set is
# copy-paste rather than re-derivation. Deliberately NOT captured: the many
# keys that merely sit at macOS's own defaults -- this machine turned out to
# differ from stock in only the handful of ways below.
# ---------------------------------------------------------------------------

# Dark mode.
# captured: defaults read NSGlobalDomain AppleInterfaceStyle  ->  Dark
defaults write NSGlobalDomain AppleInterfaceStyle -string Dark

# Language preference order -- English then Simplified Chinese. Matters more
# than it looks: it drives which language System Settings and Spotlight use.
# captured: defaults read NSGlobalDomain AppleLanguages  ->  (en-CA, zh-Hans-CA)
defaults write NSGlobalDomain AppleLanguages -array en-CA zh-Hans-CA

# Region formats (dates, times, numbers, measurement units) as Canada.
# captured: defaults read NSGlobalDomain AppleLocale  ->  en_CA
defaults write NSGlobalDomain AppleLocale -string en_CA

# Smart quote style: “double” and ‘single’.
#
# These are written as literal UTF-8 rather than the `\u201c` form that
# `defaults read` prints, because that form is a rendering artefact: feeding
# it back through `defaults write` stores the six characters `\u201c` instead
# of the one character U+201C. Verified byte-for-byte identical to the live
# values (codepoints 0x201c 0x61 0x62 0x63 0x201d) via `defaults export`.
# captured: defaults read NSGlobalDomain KB_DoubleQuoteOption  ->  \u201cabc\u201d
defaults write NSGlobalDomain KB_DoubleQuoteOption -string '“abc”'
# captured: defaults read NSGlobalDomain KB_SingleQuoteOption  ->  \u2018abc\u2019
defaults write NSGlobalDomain KB_SingleQuoteOption -string '‘abc’'

# Dock icon size.
# captured: defaults read com.apple.dock tilesize  ->  86
# (stored as a real 86.0; -int 86 reads back identically)
defaults write com.apple.dock tilesize -int 86

# No "recent applications" section. Apple ships this enabled, and it keeps
# repopulating the Dock with whatever was last opened -- which quietly undoes
# the point of arranging the Dock by hand. See macos/dock.txt.
#
# INFERRED, not captured: `defaults read com.apple.dock show-recents` returns
# nothing here, i.e. Apple's default, which is *enabled*. So this line changes
# behaviour you never explicitly set, on the grounds that a curated Dock and a
# self-refilling recents section cannot coexist. If you actually want recents
# back, this is the line to delete.
# inferred from: defaults read com.apple.dock show-recents  ->  absent (enabled)
defaults write com.apple.dock show-recents -bool false

# Tap to click on the trackpad.
# captured: defaults read com.apple.AppleMultitouchTrackpad Clicking  ->  1
# CAVEAT: trackpad preferences are per-device and are re-asserted by the
# control panel, so this may not take until logout, and may not take at all
# for the built-in trackpad on Apple Silicon. Check System Settings ->
# Keyboard -> Mouse/Trackpad rather than trusting this line.
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true

# Hot corner: bottom-left starts the screen saver (already asserted above).
# Bottom-right is set to 14 on this machine, and 14 is outside the documented
# 1-13 range -- Apple has not published what it means. Left uncaptured rather
# than guessing a magic number into a script. To add it, read the corner name
# out of System Settings -> Desktop & Dock -> Hot Corners first.
# captured: defaults read com.apple.dock wvous-br-corner  ->  14
# defaults write com.apple.dock wvous-br-corner -int 14

# ---------------------------------------------------------------------------
# Keyboard input sources: Canadian layout, Simplified Chinese (SCIM + Pinyin),
# Character Palette. This is a nested array of dicts, so it lives in a plist
# rather than a `defaults write` line.
#
# CAVEAT: com.apple.HIToolbox is cached by the input-method server, which
# often ignores programmatic changes. If the Chinese input methods do not
# appear after this runs, add them by hand in System Settings -> Keyboard ->
# Input Sources; the plist is the reference for what to enable.
#
# `defaults import` merges top-level keys rather than replacing the domain
# (verified: AppleEnabledInputSources was replaced while sibling keys such as
# AppleInputSourceHistory survived), so this does not clobber unrelated
# HIToolbox state on a machine that already has some.
# captured: defaults export com.apple.HIToolbox -> AppleEnabledInputSources
defaults import com.apple.HIToolbox "$DOT_DIR/prefs/com.apple.HIToolbox.input-sources.plist"

# ---------------------------------------------------------------------------
# What this file cannot port, for honesty's sake:
#   - TCC permissions (Accessibility, Screen Recording, Full Disk Access).
#     Requires SIP manipulation; refused from a normal shell.
#   - Control Center tile layout, menu bar arrangement.
#   - Login items and background items (per-app, no supported interface).
#   - Wallpaper, screen layout and resolution (keyed to display serials).
#   - Per-app window positions -- ~/Library/Saved Application State is
#     worthless on another machine.
#   - Any Dock entry that is a Safari "Add to Dock" web app; see dock.txt.
# ---------------------------------------------------------------------------

# Arrange the Dock (once per machine; see macos/set-dock.sh).
sh "$DOT_DIR/set-dock.sh" || echo "  set-dock failed; leaving the Dock as-is" >&2
