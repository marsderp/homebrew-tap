#!/bin/bash
# Temporary: captures Nidi screenshots on a fresh macOS runner for the README.
set -u
D=.github/shots; OUT="$GITHUB_WORKSPACE/out"; mkdir -p "$OUT"
swiftc -O -o /tmp/win $D/win.swift && swiftc -O -o /tmp/click $D/click.swift || exit 1
system_profiler SPDisplaysDataType | grep -E "Resolution|UI Looks"
brew install jakehilborn/jakehilborn/displayplacer >/dev/null 2>&1 && displayplacer list | tail -60
ID=$(displayplacer list | awk '/Persistent screen id:/{print $4; exit}')
for r in 1920x1200 1920x1080 1680x1050 1440x900; do
  displayplacer "id:$ID res:$r scaling:off origin:(0,0) degree:0" && break
done
sleep 3; system_profiler SPDisplaysDataType | grep -E "Resolution"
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
  key() { osascript -e "tell application \"System Events\" to keystroke \"$1\" using command down" 2>&1 || true; }
  read -r id x y w h < <(/tmp/win); cx=$((w / 2))
  shot start-$theme
  key 9; sleep 25; shot main-gemini-$theme
  key 6; sleep 25; shot main-chatgpt-$theme
  key d; sleep 3; shot drawer-$theme; osascript -e 'tell application "System Events" to key code 53'; sleep 2
  key 9; sleep 3
  key ,; sleep 4; shot settings-$theme
  click $((cx - 225)) 53; sleep 3; shot settings-services-$theme
  click $((cx - 135)) 53; sleep 3; shot settings-workspaces-$theme
  osascript -e 'tell application "System Events" to key code 53'; sleep 2
  osascript -e 'quit app "Nidi"'; sleep 8; pkill -x Nidi || true; sleep 2
done
ls -la "$OUT"
