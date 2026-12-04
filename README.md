**English** · [한국어](README.ko.md)

# Huddle Eye

A macOS menu bar app that shows how long each person has spoken, on top of your Slack huddle window.

<!-- Screenshot goes here: docs/assets/screenshot.png -->

> **If you are an AI agent** asked to install or set up Huddle Eye: follow [docs/agent-install.md](docs/agent-install.md) ([raw](https://raw.githubusercontent.com/tehokang/slack-huddle-eye/main/docs/agent-install.md)) from top to bottom. It has the exact commands, the checks, and the preference keys. Two rules first: do not grant the Accessibility permission yourself (only the person can turn it on), and do not use `sudo`.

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

## Install

Requires macOS 13 or later.

**Homebrew**

```bash
brew install --cask tehokang/tap/huddle-eye
```

**With an AI agent**

Paste this into Claude Code, Codex, Cursor, or another coding agent:

```text
Install Huddle Eye on this Mac. Follow https://raw.githubusercontent.com/tehokang/slack-huddle-eye/main/docs/agent-install.md step by step, and tell me which steps I have to do myself.
```

Giving the agent only the repository address (`https://github.com/tehokang/slack-huddle-eye`) also works. The note at the top of this page sends it to the guide.

The guide is [docs/agent-install.md](docs/agent-install.md). The agent installs and starts the app. You turn on the Accessibility permission yourself.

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

| Setting | Values | Default |
| --- | --- | --- |
| Speaking limit | 10 s to 60 min | 2 min |
| Meeting goal | Off, or 1 to 180 min | 15 min |
| Ignore short sounds | Off, or 0.1 s to 10 s | 0.5 s |
| When you rejoin a huddle | Continue if within 5 min, always start over, always continue | Continue if within 5 min |
| List | Everyone, only people who spoke, only the current speaker | Everyone |
| Speaking share bars | On / Off | On |
| Text size | 100% to 250% | 100% |
| Flash on overrun | On / Off | On |
| Sound on overrun | On / Off | Off |
| Hide from screen sharing | On / Off | On |
| Launch at login | On / Off | Off |

Other menu items: **Show HUD** (brings the HUD back to its default place), **Reset times**, **Copy summary**, **Quit**.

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

Run the probe. It prints what the app reads from Slack for 15 seconds, without showing the HUD.

```bash
"/Applications/Huddle Eye.app/Contents/MacOS/HuddleEye" --probe
```

- No permission: allow Huddle Eye under Accessibility, then try again.
- Output says the tiles could not be read while a huddle is open: Slack probably changed its window structure in an update. Please open an issue with the Slack version and the probe output.
- HUD is not shown: it appears only while a huddle window is open. If a huddle is open and you still cannot see it, choose **Show HUD** from the menu bar icon.
- Screenshots of the HUD fail: turn off "Hide from screen sharing" in Settings, take the screenshot, then turn it on again.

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
