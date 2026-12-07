#!/bin/bash
# Temporary: captures Nidi screenshots on a fresh macOS runner for the README.
set -u
D=.github/shots; OUT="$GITHUB_WORKSPACE/out"; mkdir -p "$OUT"
swiftc -O -o /tmp/win $D/win.swift && swiftc -O -o /tmp/click $D/click.swift || exit 1
system_profiler SPDisplaysDataType | grep -E "Resolution|UI Looks"
brew install --cask marsderp/tap/nidi || exit 1
defaults read /Applications/Nidi.app/Contents/Info.plist CFBundleShortVersionString
CFG="$HOME/Library/Application Support/com.marsderp.nidi"; mkdir -p "$CFG"; cp $D/config.json "$CFG/config.json"
osascript -e 'tell application "Finder" to set visible of every process whose visible is true and name is not "Finder" to false' 2>&1 || true

shot() { # name
  read -r id x y w h < <(/tmp/win); echo "window $id $x $y $w $h"
  screencapture -x "$OUT/$1-full.png"
  [ "$id" != none ] && screencapture -x -o -l"$id" "$OUT/$1.png"
}
click() { # x y relative to the window; negative = from right/bottom
  read -r id x y w h < <(/tmp/win)
  local cx=$1 cy=$2; [ "$cx" -lt 0 ] && cx=$((w + cx)); [ "$cy" -lt 0 ] && cy=$((h + cy))
  /tmp/click $((x + cx)) $((y + cy))
}

for theme in light dark; do
  if [ $theme = dark ]; then defaults write -g AppleInterfaceStyle Dark; else defaults delete -g AppleInterfaceStyle 2>/dev/null; fi
  osascript -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $([ $theme = dark ] && echo true || echo false)" 2>&1 || true
  open -a Nidi; sleep 25
  osascript -e 'tell application "System Events" to tell process "Nidi" to set position of window 1 to {60, 60}' -e 'tell application "System Events" to tell process "Nidi" to set size of window 1 to {1280, 800}' 2>&1 || true
  osascript -e 'tell application "Nidi" to activate' 2>&1 || true
  sleep 5
  shot start-$theme
  click 34 333; sleep 25; shot main-chatgpt-$theme
  click 34 441; sleep 25; shot main-perplexity-$theme
  click 34 387; sleep 20; shot main-claude-$theme
  click 34 333; sleep 3
  click 34 486; sleep 3; shot drawer-$theme; click 34 486; sleep 2
  osascript -e 'tell application "System Events" to keystroke "," using command down' 2>&1 || true
  sleep 4; shot settings-$theme
  osascript -e 'quit app "Nidi"'; sleep 8; pkill -x Nidi || true; sleep 2
done
ls -la "$OUT"
