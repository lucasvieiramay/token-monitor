# Token Monitor

A tiny macOS menu bar app that shows how much of your Claude usage limits
you have used (the 5-hour window and the weekly limit), for as many Claude
Code accounts as you want.

- **Menu bar:** a progress ring + `%` for the metric you pick (**5h** or
  **Week**) of the account you pick. It turns orange at 80% and red at 95%.
- **Click it:** one card per account with the 5-hour window, the week and the
  per-model weekly limits, each with when it resets.

<p align="center">
  <img src="docs/images/menu-bar.png" alt="Token Monitor ring in the menu bar showing 84%" width="115"><br><br>
  <img src="docs/images/popover.png" alt="Token Monitor popover with three accounts" width="376">
</p>

## Install

1. Download `TokenMonitor.dmg` from the
   [latest release](../../releases/latest).
2. Open it and drag **TokenMonitor** into **Applications**.
3. Open the app. It is not notarized by Apple (that needs a paid developer
   account), so the first time macOS blocks it:
   - **macOS 15 or newer:** click **Done** on the warning, then go to
     **System Settings → Privacy & Security**, scroll down to the message
     about TokenMonitor and click **Open Anyway**.
   - **macOS 14:** right-click the app → **Open** → **Open**.

   Or, from the terminal:
   `xattr -dr com.apple.quarantine /Applications/TokenMonitor.app`

Requires macOS 14 or newer (Apple Silicon or Intel) and Claude Code logged in
on each account you want to track.

## Adding accounts

Accounts are added by hand: click the ring → **Accounts** (or the prompt shown
when there are none) → give it a name and pick that account's Claude Code
config folder:

| Account | Folder |
|---------|--------|
| default | `~/.claude` |
| others  | whatever you use as `CLAUDE_CONFIG_DIR`, e.g. `~/.claude-work` |

You can rename, reorder and remove accounts. Everything is saved in the app's
preferences. There is also a "launch at login" toggle.

## How it works

Claude Code stores its login in the macOS Keychain under a name derived from
the config folder (`Claude Code-credentials` for `~/.claude`, and
`Claude Code-credentials-<first 8 hex chars of sha256(absolute path)>` for any
other folder). Token Monitor reads that item with
`/usr/bin/security find-generic-password`, takes the access token and calls
`GET https://api.anthropic.com/api/oauth/usage`.

- **Read-only.** It never refreshes the token: refreshing rotates the refresh
  token and could log Claude Code out.
- The token only lives in memory during the request. It is never saved,
  logged or sent anywhere other than `api.anthropic.com`.
- It refreshes every 5 minutes, when you open the popover if the data is
  older than 1 minute, and on the refresh button. On HTTP 429 it waits for
  `Retry-After` (or 5 minutes) for that account.

**"Token expired":** the account's access token has expired
(or the API returned 401). Open Claude Code on that account and send any
message; it refreshes the token itself and the app picks it up on the next
cycle.

**"Logged out":** the Keychain item exists but its tokens are empty, which
is what Claude Code leaves behind after a logout. Run `/login` in Claude Code
using that folder. (The Claude desktop app keeps its own login, so being
signed in there does not count.)

**"Credential not found":** there is no Keychain
item for that folder. Check the path, or run `/login` in Claude Code using
that folder.

## Build from source

Only the Command Line Tools are needed (`xcode-select --install`), no Xcode.

```sh
make test   # run the tests
make run    # build, assemble TokenMonitor.app, install to ~/Applications and open it
make dmg    # build/TokenMonitor.dmg (universal: Apple Silicon + Intel)
```

Run the app with `--demo` to see it with fake accounts and numbers (that is
how the screenshots above are made):
`"$(swift build --show-bin-path)/TokenMonitor" --demo`

Two quirks of building without Xcode: in the macOS 27 SDK SwiftUI's `@State`
is a macro whose plugin only ships with Xcode, so the app keeps UI state in
its `@Observable` store instead; and `make test` passes the swift-testing
macro plugin path explicitly.

## Disclaimer

This is an unofficial project, not affiliated with or endorsed by Anthropic.
It relies on an undocumented endpoint that may change or stop working at any
time.

## License

[MIT](LICENSE)
