# Claude Usage Bar

Your Claude plan's usage in the Mac's menu bar, always visible:

**26%** 3h 29m · **6%** 6d

| Shown | Means |
| --- | --- |
| **26%** 3h 29m | 26% of the 5-hour session is used, and it resets in 3 hours 29 minutes |
| **6%** 6d | 6% of the week is used, and it resets in 6 days (hours and minutes on its last day) |

The percentages turn orange, then red, at the levels Anthropic sets (75% and 90% at the time of writing). A
click shows when each limit resets, weekly limits per model if the plan has them, and Refresh, Open at login
and Quit.

It counts everything on the plan: claude.ai, Claude Code, desktop and mobile.

This is a personal project, not made or endorsed by Anthropic.

## Install

Needs macOS 14 or later, and Claude Code signed in on the same Mac with a Claude plan.

1. Download `Claude-Usage-Bar.dmg` from the
   [latest release](https://github.com/brunovidasi/claude-usage-bar/releases/latest) and open it.
2. Drag the app into Applications, and open it from there.
3. macOS blocks it the first time, because it isn't signed with a paid Apple developer account. Go to
   System Settings, Privacy & Security, scroll down, and click **Open Anyway**.

The first time, it also sets itself to open at login; the menu switches that off.

### From the code

Needs Xcode as well.

    scripts/install.sh

This builds the app, puts it in `~/Applications` and opens it. Run it again after a change to the code.

## How it works

- Every 5 minutes, when the Mac wakes and when the menu opens, it asks
  `https://api.anthropic.com/api/oauth/usage`.
- It signs in with the login Claude Code keeps in the Keychain. It only reads that login, never saves or
  renews it, and sends it only to `api.anthropic.com`.
- It keeps the last reading (percentages and times, not the login) in its preferences, to show on opening.

## When the numbers are greyed out

They are the last ones read, and the menu says why. Usually the login has expired: it lasts a few hours and
only Claude Code renews it, so use Claude Code once. `– 5h` or `– 7d` means the limit has reset since the last reading.

The address isn't a documented Anthropic API, so it may change. If the menu says the answer can't be read,
`Sources/UsageCore/Usage.swift` is the place to fix.

## Development

    swift test
    scripts/build.sh
    "dist/Claude Usage Bar.app/Contents/MacOS/ClaudeUsageBar" --print

`--print` takes one reading and prints it without opening the app.

`scripts/dmg.sh` makes `dist/Claude-Usage-Bar.dmg`, for Apple silicon and Intel, to attach to a release.
