# Install Huddle Eye: guide for AI agents

This page is written for an AI coding agent (Claude Code, Codex, Cursor, and similar) that a person has asked to install Huddle Eye on their Mac. Follow the steps in order. Humans can use it too, but the [README](../README.md) is shorter.

Huddle Eye is a macOS menu bar app. It shows how long each person has spoken, in a small window (the HUD) above the Slack huddle window.

- Repository: https://github.com/tehokang/slack-huddle-eye
- Bundle ID: `me.tehokang.huddle-eye`
- App path after install: `/Applications/Huddle Eye.app`
- Signed with a Developer ID and notarized by Apple

## Rules for the agent

1. **Do not grant the Accessibility permission yourself.** Only the person can turn it on in System Settings. Do not edit the TCC database, do not use `tccutil`, and do not script the System Settings window. Open the right pane and ask the person to flip the switch (step 4).
2. **Do not install Homebrew without asking.** If Homebrew is missing, use the direct download in step 2B, or ask the person first.
3. **Do not use `sudo`.** No step here needs it.
4. **Do not paste probe output into chats, issues, or logs.** It contains the names of the people in the huddle.
5. At the end, report what you did and what the person still has to do (see "What to tell the person").

## Step 1. Check the Mac

```bash
sw_vers -productVersion                        # must be 13.0 or later
ls -d /Applications/Slack.app 2>/dev/null      # the Slack desktop app
command -v brew                                # Homebrew, optional
```

- macOS older than 13: stop and tell the person. Huddle Eye does not run there.
- No Slack desktop app: Huddle Eye reads the Slack desktop app only. It does not work with Slack in a browser. You can still install, but tell the person.

## Step 2A. Install with Homebrew (preferred)

```bash
brew install --cask tehokang/tap/huddle-eye
```

## Step 2B. Install without Homebrew

```bash
set -euo pipefail
tmp="$(mktemp -d)"
url="$(curl -fsSL https://api.github.com/repos/tehokang/slack-huddle-eye/releases/latest \
  | grep -o '"browser_download_url": *"[^"]*\.zip"' | head -1 | sed 's/.*"\(https[^"]*\)"/\1/')"
curl -fsSL "$url" -o "$tmp/HuddleEye.zip"
ditto -x -k "$tmp/HuddleEye.zip" "$tmp/unzipped"
pkill -x HuddleEye 2>/dev/null || true
rm -rf "/Applications/Huddle Eye.app"
ditto "$tmp/unzipped/Huddle Eye.app" "/Applications/Huddle Eye.app"
```

## Step 3. Verify and start

```bash
spctl -a -vv "/Applications/Huddle Eye.app"    # expect: accepted, source=Notarized Developer ID
defaults read "/Applications/Huddle Eye.app/Contents/Info.plist" CFBundleShortVersionString
open -a "Huddle Eye"
sleep 3; pgrep -x HuddleEye                    # prints a process ID when it is running
```

If `spctl` does not say `accepted`, stop. Do not remove the quarantine attribute to force it open. Tell the person.

On the first launch the app opens its Settings window once and macOS asks for the Accessibility permission. There is no Dock icon. Look for the eye icon in the menu bar.

## Step 4. Ask the person to allow Accessibility

Open the pane for them:

```bash
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
```

Then ask the person to turn on **Huddle Eye** in **System Settings > Privacy & Security > Accessibility**. The app notices the change by itself. No restart is needed.

You cannot check this permission from a terminal. A command you run is checked against the terminal app's permission, not Huddle Eye's. So confirm with the person: during a huddle, the HUD shows names and times when the permission is on, and a "permission needed" notice with a button when it is off.

## Step 5. Try it

Ask the person to start or join a Slack huddle and open the huddle window. The HUD appears at the top center of that window. It hides when the huddle ends.

## Optional. Set preferences from the command line

The person can change everything in **Settings…** from the menu bar icon. If they ask you to set values, quit the app first, write the values, then start it again. The app reads them only at launch.

```bash
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'
defaults write me.tehokang.huddle-eye textScale -float 1.5
open -a "Huddle Eye"
```

| Key | Type | Values | Default |
| --- | --- | --- | --- |
| `limitSeconds` | float | 10 to 3600. Speaking limit per person | 120 |
| `meetingGoalSeconds` | float | 60 to 10800, or 0 for no goal | 900 |
| `minSpeechSeconds` | float | 0 to 10. Sounds shorter than this are ignored. 0 turns it off | 0.5 |
| `rejoinMode` | string | `resumeIfSoon`, `alwaysReset`, `alwaysResume` | `resumeIfSoon` |
| `listMode` | string | `all`, `spokenOnly`, `currentOnly` | `all` |
| `showShare` | bool | Speaking share bars | true |
| `textScale` | float | 1.0 to 2.5. Text size of the HUD (version 0.1.4 and later) | 1.0 |
| `alertFlash` | bool | Flash the row when someone passes the limit | true |
| `alertSound` | bool | Play a sound when someone passes the limit | false |
| `hideFromCapture` | bool | Hide the HUD from screen sharing and screenshots | true |

A value outside its range falls back to the default. "Launch at login" is not a preference key. The person turns it on in Settings.

## Upgrade

```bash
brew update --force && brew upgrade --cask huddle-eye
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'; sleep 2; open -a "Huddle Eye"
```

`--force` matters. Without it, Homebrew can answer "Not upgrading huddle-eye, the latest version is already installed" from a stale copy of the tap. Restarting the app clears the times counted so far, so do not upgrade in the middle of a meeting without asking.

Installed without Homebrew: run step 2B again, then step 3.

## Uninstall

```bash
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'
brew uninstall --cask huddle-eye          # add --zap to also remove the preferences
```

Installed without Homebrew: `rm -rf "/Applications/Huddle Eye.app"` and, for the preferences, `defaults delete me.tehokang.huddle-eye`.

## Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| No HUD during a huddle | The huddle window must be open and on screen. The small huddle control in the Slack sidebar is not enough. In version 0.1.5 and later, choose **Show HUD** from the menu bar icon to bring the HUD back to its default place. |
| HUD shows "permission needed" | Step 4 is not done. |
| HUD says it cannot read the speakers | Slack probably changed its window structure in an update. Ask the person to open an issue with the Slack version. |
| Screenshots of the HUD fail or come out empty | "Hide from screen sharing" is on. Turn it off in Settings to take the screenshot, then turn it on again. |
| The person's own time goes up while they are silent | Slack marks an unmuted microphone as speaking when it picks up noise. Mute, or raise "Ignore short sounds" in Settings. |

To see what the app reads from Slack, run the probe for 15 seconds. It needs the Accessibility permission for the terminal app you run it from, and its output contains participant names.

```bash
"/Applications/Huddle Eye.app/Contents/MacOS/HuddleEye" --probe
```

## What to tell the person

When you finish, tell them these things in plain words:

- Which version you installed and that it is running (eye icon in the menu bar, no Dock icon).
- That they must turn on Huddle Eye under Accessibility themselves, if they have not yet.
- That the HUD appears only while a Slack huddle window is open, and only on their own Mac. Teammates who want it install it themselves.
- That speaking time is counted on their Mac only. It is not saved to disk and not sent anywhere. The app makes no network connections and does not record audio.
- That Huddle Eye is not an official Slack product, and a Slack update can break it.
