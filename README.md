**English** · [한국어](README.ko.md)

# Huddle Eye

A macOS menu bar app that shows how long each person has spoken, on top of your Slack huddle window.

<!-- Screenshot goes here: docs/assets/screenshot.png -->

## Install with an AI agent

Give this to Claude Code, Codex, Cursor, or another coding agent:

```text
Install Huddle Eye on this Mac. Follow "Install with an AI agent" in https://raw.githubusercontent.com/tehokang/slack-huddle-eye/main/README.md and tell me which steps I have to do myself.
```

The rest of this section is for the agent. Follow it in order.

**Rules**

1. Do not grant the Accessibility permission yourself. Only the person can turn it on. Do not edit the TCC database, do not use `tccutil`, and do not script the System Settings window.
2. Do not install Homebrew without asking. If it is missing, use the direct download in step 2.
3. Do not use `sudo`. No step needs it.
4. Do not paste `--probe` output into chats, issues, or logs. It contains the names of the people in the huddle.

**1. Check the Mac**

```bash
sw_vers -productVersion                        # must be 13.0 or later
ls -d /Applications/Slack.app 2>/dev/null      # the Slack desktop app
command -v brew                                # Homebrew, optional
```

On macOS older than 13, stop and tell the person. Huddle Eye reads the Slack desktop app only, not Slack in a browser. If the desktop app is missing, you can still install, but tell the person.

**2. Install**

With Homebrew:

```bash
brew install --cask tehokang/tap/huddle-eye
```

Without Homebrew:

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

**3. Verify and start**

```bash
spctl -a -vv "/Applications/Huddle Eye.app"    # expect: accepted, source=Notarized Developer ID
defaults read "/Applications/Huddle Eye.app/Contents/Info.plist" CFBundleShortVersionString
open -a "Huddle Eye"
sleep 3; pgrep -x HuddleEye                    # prints a process ID when it is running
```

If `spctl` does not say `accepted`, stop and tell the person. Do not remove the quarantine attribute to force it open. The app has no Dock icon. It shows an eye icon in the menu bar and opens its Settings window once on the first launch.

**4. Ask the person to allow Accessibility**

```bash
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
```

Ask the person to turn on **Huddle Eye** in **System Settings > Privacy & Security > Accessibility**. The app notices the change by itself. You cannot check this permission from a terminal, because a command you run is checked against the terminal app's permission. Ask the person instead.

**5. Tell the person**

- Which version you installed, and that it is running (eye icon in the menu bar, no Dock icon).
- That they must turn on Huddle Eye under Accessibility themselves, if they have not yet.
- That the HUD appears only while a Slack huddle window is open, and only on their own Mac.
- That speaking time is counted on their Mac only, is not saved or sent anywhere, and no audio is recorded.
- That Huddle Eye is not an official Slack product, and a Slack update can break it.

To change settings, upgrade, or uninstall for the person, see [Settings](#settings) and [Upgrade and uninstall](#upgrade-and-uninstall) below.

## Features

- Shows a small HUD above the huddle window while a huddle is open. It hides when the huddle ends.
- Detects who is speaking and adds up speaking time per person.
- Top row is the current speaker. Others follow, with their totals.
- Turns yellow at 75% of the limit and red when the limit is passed.
- Optional: meeting timer with a goal, speaking share bars, flash or sound on overrun, list filters.
- Ignores very short sounds (coughs, clicks) so they do not count as speech.
- "Copy summary" puts the totals on your clipboard as text.
- Tries to hide the HUD from screen sharing.
- English and Korean UI. It follows your system language.

## Install by hand

Requires macOS 13 or later.

**Homebrew**

```bash
brew install --cask tehokang/tap/huddle-eye
```

**GitHub Releases**

1. Download `HuddleEye-0.1.5.zip` from [Releases](https://github.com/tehokang/slack-huddle-eye/releases).
2. Unzip it and move `Huddle Eye.app` to `/Applications`.

## First run

1. Open Huddle Eye. A menu bar icon appears. There is no Dock icon.
2. The Settings window opens once on the first launch.
3. Allow access: **System Settings > Privacy & Security > Accessibility**, then turn on Huddle Eye.
4. Start a Slack huddle. The HUD appears above the huddle window.

Huddle Eye needs the Accessibility permission to read the huddle window. Without it, the HUD shows a short notice and a button that opens System Settings.

## Settings

Open **Settings…** (⌘,) from the menu bar icon. Changes apply at once.

| Setting | Values | Default | Key |
| --- | --- | --- | --- |
| Speaking limit | 10 s to 60 min | 2 min | `limitSeconds` (float, 10 to 3600) |
| Meeting goal | Off, or 1 to 180 min | 15 min | `meetingGoalSeconds` (float, 60 to 10800, 0 is off) |
| Ignore short sounds | Off, or 0.1 s to 10 s | 0.5 s | `minSpeechSeconds` (float, 0 to 10, 0 is off) |
| When you rejoin a huddle | Continue if within 5 min, always start over, always continue | Continue if within 5 min | `rejoinMode` (string: `resumeIfSoon`, `alwaysReset`, `alwaysResume`) |
| List | Everyone, only people who spoke, only the current speaker | Everyone | `listMode` (string: `all`, `spokenOnly`, `currentOnly`) |
| Speaking share bars | On / Off | On | `showShare` (bool) |
| Text size | 100% to 250% | 100% | `textScale` (float, 1.0 to 2.5) |
| Flash on overrun | On / Off | On | `alertFlash` (bool) |
| Sound on overrun | On / Off | Off | `alertSound` (bool) |
| Hide from screen sharing | On / Off | On | `hideFromCapture` (bool) |
| Launch at login | On / Off | Off | Settings window only |

Other menu items: **Show HUD** (brings the HUD back to its default place), **Reset times**, **Copy summary**, **Quit**.

The Key column is for setting values from the command line. The app reads them only at launch, so quit it first. A value outside its range falls back to the default.

```bash
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'
defaults write me.tehokang.huddle-eye textScale -float 1.5
open -a "Huddle Eye"
```

## Upgrade and uninstall

Upgrade with Homebrew, then restart the app:

```bash
brew update --force && brew upgrade --cask huddle-eye
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'; sleep 2; open -a "Huddle Eye"
```

Without `--force`, Homebrew can say the latest version is already installed, from a stale copy of the tap. Restarting clears the times counted so far, so do not upgrade in the middle of a meeting. If you installed without Homebrew, download and replace the app again.

Uninstall:

```bash
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'
brew uninstall --cask huddle-eye          # add --zap to also remove the preferences
```

Without Homebrew: `rm -rf "/Applications/Huddle Eye.app"`, and `defaults delete me.tehokang.huddle-eye` for the preferences.

## How it works

![Huddle Eye architecture: the Slack huddle window is read through the macOS Accessibility API, speaking time is counted per person, and the result is shown in a HUD window. Everything runs on your Mac.](docs/assets/architecture.svg)

Slack is an Electron app. Huddle Eye turns on its accessibility tree, then reads the participant tiles and the "active speaker" mark in the huddle window. Every 0.25 seconds it adds the elapsed time to whoever is marked as speaking. When no huddle is open, it checks only every 2 seconds.

An interactive version of the diagram is in [docs/architecture/architecture.html](docs/architecture/architecture.html).

## Build from source

You need the Xcode command line tools (`xcode-select --install`).

```bash
git clone https://github.com/tehokang/slack-huddle-eye.git
cd slack-huddle-eye
scripts/bundle.sh release
open "build/Huddle Eye.app"
```

To run without making an app bundle:

```bash
swift run -c release HuddleEye
```

In that case, macOS asks for the Accessibility permission for the terminal app you ran it from. If you rebuild, macOS may ask again.

## Troubleshooting

Run the probe. It prints what the app reads from Slack for 15 seconds, without showing the HUD. It needs the Accessibility permission for the terminal app you run it from, and its output contains participant names.

```bash
"/Applications/Huddle Eye.app/Contents/MacOS/HuddleEye" --probe
```

- No permission: allow Huddle Eye under Accessibility, then try again.
- Output says the tiles could not be read while a huddle is open: Slack probably changed its window structure in an update. Please open an issue with the Slack version and the probe output, with the names removed.
- HUD is not shown: it appears only while a huddle window is open. The small huddle control in the Slack sidebar is not enough. If a huddle window is open and you still cannot see it, choose **Show HUD** from the menu bar icon.
- Screenshots of the HUD fail: turn off "Hide from screen sharing" in Settings, take the screenshot, then turn it on again.
- Your own time goes up while you are silent: Slack marks an unmuted microphone as speaking when it picks up noise. Mute, or raise "Ignore short sounds" in Settings.

## Limitations

- It reads the Slack desktop app on your Mac. Only you see the HUD. Teammates who want it run the app themselves.
- It depends on Slack's internal names for the huddle window. A Slack update can break it.
- "Hide from screen sharing" may be ignored by some macOS versions or capture methods.
- If Slack is not set to English or Korean, participant names can show as the raw label text.
- While running, Slack builds its accessibility tree continuously, which can add some load.
- Measured with a huddle opened alone (Slack 4.47.65, macOS 26.3): about 1% CPU and about 53 MB of memory for the app.

## Privacy

Speaking time is calculated on your Mac only. It is not saved to disk and not sent anywhere. Huddle Eye makes no network connections. It does not record audio.

## Disclaimer

Huddle Eye is not an official Slack product and is not affiliated with Slack Technologies (Salesforce). Slack is a trademark of its owner. A Slack update may stop it from working. It is provided as is, without warranty.

## License

[MIT](LICENSE) © 2026 Teho Kang
