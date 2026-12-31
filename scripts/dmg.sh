#!/bin/zsh
# Builds "dist/Claude-Usage-Bar.dmg" to give to others: the app, a link to Applications and how to open it.
set -euo pipefail
cd "${0:A:h}/.."

scripts/build.sh --universal
folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
cp -R "dist/Claude Usage Bar.app" "$folder/"
ln -s /Applications "$folder/Applications"
cat > "$folder/Read me first.txt" <<'TEXT'
Claude Usage Bar shows how much of your Claude plan you have used, in the menu bar.

You need macOS 14 or later, and Claude Code signed in on this Mac with a Claude plan.

1. Drag Claude Usage Bar into Applications.
2. Open it from Applications. macOS will say it can't check the app. Click Done, not Move to Trash.
3. Go to System Settings, Privacy & Security, scroll down, and click Open Anyway.

You only do this once. The app then sits in the menu bar, at the top right of the screen, and opens
at login. Click it to see each limit, to switch off opening at login, or to quit.

It reads the login Claude Code keeps on your Mac, and sends it only to Anthropic.
The code: https://github.com/brunovidasi/claude-usage-bar
TEXT
hdiutil create -quiet -ov -format UDZO -fs HFS+ -volname "Claude Usage Bar" -srcfolder "$folder" dist/Claude-Usage-Bar.dmg
echo "Built dist/Claude-Usage-Bar.dmg"
