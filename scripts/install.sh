#!/bin/zsh
# Builds the app, puts it in ~/Applications in place of the last one, and opens it.
set -euo pipefail
cd "${0:A:h}/.."

scripts/build.sh
app="$HOME/Applications/Claude Usage Bar.app"
mkdir -p "$HOME/Applications"
pkill -f "$app/Contents/MacOS/ClaudeUsageBar" && sleep 1 || true
rm -rf "$app"
cp -R "dist/Claude Usage Bar.app" "$app"
open "$app"
echo "Installed $app"
