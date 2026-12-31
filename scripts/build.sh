#!/bin/zsh
# Builds "dist/Claude Usage Bar.app", without an Apple developer signature.
# For this Mac's processor, or with --universal for Apple silicon and Intel.
set -euo pipefail
cd "${0:A:h}/.."

flags=(-c release)
[[ "${1:-}" == --universal ]] && flags+=(--arch arm64 --arch x86_64)
swift build $flags
app="dist/Claude Usage Bar.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build $flags --show-bin-path)/ClaudeUsageBar" "$app/Contents/MacOS/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>ClaudeUsageBar</string>
    <key>CFBundleIdentifier</key><string>dev.vidasi.claude-usage-bar</string>
    <key>CFBundleName</key><string>Claude Usage Bar</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$app"
echo "Built $app"
