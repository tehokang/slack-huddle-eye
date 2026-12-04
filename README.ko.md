[English](README.md) · **한국어**

# Huddle Eye

슬랙 허들 창 위에 사람별 발언 시간을 보여 주는 macOS 메뉴 막대 앱입니다.

<!-- 화면 캡처 자리: docs/assets/screenshot.png -->

## AI 에이전트로 설치

Claude Code, Codex, Cursor 같은 코딩 에이전트에 아래 문장을 줍니다.

```text
이 맥에 Huddle Eye를 설치해 줘. https://raw.githubusercontent.com/tehokang/slack-huddle-eye/main/README.ko.md 의 「AI 에이전트로 설치」를 따르고, 내가 직접 해야 하는 단계를 알려 줘.
```

이 절의 나머지는 에이전트가 읽는 내용입니다. 순서대로 따릅니다.

**규칙**

1. 손쉬운 사용 권한을 직접 켜지 않습니다. 사용자만 켤 수 있습니다. TCC 데이터베이스를 고치거나, `tccutil`을 쓰거나, 시스템 설정 창을 스크립트로 조작하지 않습니다.
2. Homebrew를 묻지 않고 설치하지 않습니다. 없으면 2단계의 직접 내려받기를 씁니다.
3. `sudo`를 쓰지 않습니다. 필요한 단계가 없습니다.
4. `--probe` 출력을 대화, 이슈, 로그에 붙이지 않습니다. 허들 참가자 이름이 들어 있습니다.

**1. 맥 확인**

```bash
sw_vers -productVersion                        # 13.0 이상이어야 함
ls -d /Applications/Slack.app 2>/dev/null      # 슬랙 데스크톱 앱
command -v brew                                # Homebrew, 없어도 됨
```

macOS가 13보다 낮으면 멈추고 사용자에게 알립니다. Huddle Eye는 슬랙 데스크톱 앱만 읽고, 브라우저의 슬랙은 읽지 못합니다. 데스크톱 앱이 없어도 설치는 할 수 있지만 사용자에게 알립니다.

**2. 설치**

Homebrew가 있을 때:

```bash
brew install --cask tehokang/tap/huddle-eye
```

Homebrew가 없을 때:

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

**3. 확인하고 실행**

```bash
spctl -a -vv "/Applications/Huddle Eye.app"    # accepted, source=Notarized Developer ID 가 나와야 함
defaults read "/Applications/Huddle Eye.app/Contents/Info.plist" CFBundleShortVersionString
open -a "Huddle Eye"
sleep 3; pgrep -x HuddleEye                    # 실행 중이면 프로세스 번호가 나옴
```

`spctl`이 `accepted`라고 하지 않으면 멈추고 사용자에게 알립니다. 격리 속성을 지워 억지로 열지 않습니다. 앱은 Dock 아이콘이 없습니다. 메뉴 막대에 눈 모양 아이콘이 생기고, 처음 실행하면 설정 창이 한 번 열립니다.

**4. 사용자에게 손쉬운 사용 허용을 부탁**

```bash
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
```

**시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용**에서 **Huddle Eye**를 켜 달라고 부탁합니다. 앱이 변화를 스스로 알아챕니다. 이 권한은 터미널에서 확인할 수 없습니다. 실행한 명령은 터미널 앱의 권한으로 판정되기 때문입니다. 사용자에게 물어 확인합니다.

**5. 사용자에게 알릴 것**

- 설치한 버전, 그리고 실행 중이라는 것(메뉴 막대의 눈 모양 아이콘, Dock 아이콘 없음).
- 아직 안 했다면 손쉬운 사용에서 Huddle Eye를 직접 켜야 한다는 것.
- HUD는 슬랙 허들 창이 열려 있을 때만, 자기 맥에서만 보인다는 것.
- 발언 시간은 자기 맥 안에서만 계산하고, 저장하거나 보내지 않으며, 음성을 녹음하지 않는다는 것.
- Huddle Eye는 Slack의 공식 제품이 아니고, 슬랙 업데이트로 동작하지 않을 수 있다는 것.

설정 변경, 업그레이드, 삭제를 대신 할 때는 아래 [설정](#설정)과 [업그레이드와 삭제](#업그레이드와-삭제)를 봅니다.

## 기능

- 허들이 열리면 허들 창 위에 작은 HUD를 띄웁니다. 허들이 끝나면 숨깁니다.
- 지금 말하는 사람을 알아내 사람별 발언 시간을 더해 갑니다.
- 맨 윗줄은 지금 말하는 사람입니다. 나머지 참가자는 누적 시간과 함께 아래에 나옵니다.
- 제한 시간의 75%부터 노랑, 넘으면 빨강으로 바뀝니다.
- 선택 기능: 목표 시간이 있는 회의 시계, 발언 비율 막대, 초과 시 깜빡임·소리, 목록 걸러 보기.
- 아주 짧은 소리(기침, 클릭)는 발언으로 세지 않습니다.
- 「요약 복사」로 결과를 글로 클립보드에 넣을 수 있습니다.
- 화면 공유에서 HUD를 숨기도록 시도합니다.
- 화면 언어는 한국어와 영어이고 시스템 언어를 따릅니다.

## 직접 설치

macOS 13 이상이 필요합니다.

**Homebrew**

```bash
brew install --cask tehokang/tap/huddle-eye
```

**GitHub Releases에서 내려받기**

1. [Releases](https://github.com/tehokang/slack-huddle-eye/releases)에서 `HuddleEye-0.1.5.zip`을 내려받습니다.
2. 압축을 풀고 `Huddle Eye.app`을 `/Applications`로 옮깁니다.

## 처음 실행

1. Huddle Eye를 엽니다. 메뉴 막대에 아이콘이 생기고 Dock 아이콘은 없습니다.
2. 처음 실행하면 설정 창이 한 번 열립니다.
3. 권한을 허용합니다. **시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용**에서 Huddle Eye를 켭니다.
4. 슬랙 허들을 시작합니다. 허들 창 위에 HUD가 나타납니다.

허들 창을 읽으려면 손쉬운 사용 권한이 필요합니다. 권한이 없으면 HUD에 안내 문구와 시스템 설정을 여는 버튼이 나옵니다.

## 설정

메뉴 막대 아이콘에서 **설정…**(⌘,)을 엽니다. 바꾸면 바로 반영됩니다.

| 항목 | 값 | 기본 | 키 |
| --- | --- | --- | --- |
| 발언 제한 | 10초 ~ 60분 | 2분 | `limitSeconds` (float, 10~3600) |
| 회의 목표 시간 | 끔, 또는 1 ~ 180분 | 15분 | `meetingGoalSeconds` (float, 60~10800, 0은 끔) |
| 짧은 소리 무시 | 끔, 또는 0.1초~10초 | 0.5초 | `minSpeechSeconds` (float, 0~10, 0은 끔) |
| 허들에 다시 들어오면 | 5분 안이면 이어서, 항상 처음부터, 항상 이어서 | 5분 안이면 이어서 | `rejoinMode` (string: `resumeIfSoon`, `alwaysReset`, `alwaysResume`) |
| 목록 표시 | 전체, 말한 사람만, 지금 말하는 사람만 | 전체 | `listMode` (string: `all`, `spokenOnly`, `currentOnly`) |
| 발언 비율 막대 | 켬 / 끔 | 켬 | `showShare` (bool) |
| 글자 크기 | 100%~250% | 100% | `textScale` (float, 1.0~2.5) |
| 초과 시 깜빡임 | 켬 / 끔 | 켬 | `alertFlash` (bool) |
| 초과 시 소리 | 켬 / 끔 | 끔 | `alertSound` (bool) |
| 화면 공유에서 숨김 | 켬 / 끔 | 켬 | `hideFromCapture` (bool) |
| 로그인 시 실행 | 켬 / 끔 | 끔 | 설정 창에서만 |

메뉴의 다른 항목: **HUD 보이기**(HUD를 기본 자리로 다시 불러옵니다), **시간 초기화**, **요약 복사**, **종료**.

키 열은 명령줄에서 값을 바꿀 때 씁니다. 앱은 실행할 때만 값을 읽으므로 먼저 종료합니다. 범위를 벗어난 값은 기본값으로 돌아갑니다.

```bash
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'
defaults write me.tehokang.huddle-eye textScale -float 1.5
open -a "Huddle Eye"
```

## 업그레이드와 삭제

Homebrew로 업그레이드한 뒤 앱을 다시 실행합니다.

```bash
brew update --force && brew upgrade --cask huddle-eye
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'; sleep 2; open -a "Huddle Eye"
```

`--force`가 없으면 Homebrew가 오래된 탭 사본을 보고 이미 최신이라고 답할 수 있습니다. 앱을 다시 실행하면 그때까지 센 시간이 지워지므로 회의 중에는 업그레이드하지 않습니다. Homebrew 없이 설치했다면 앱을 다시 내려받아 바꿉니다.

삭제:

```bash
osascript -e 'tell application id "me.tehokang.huddle-eye" to quit'
brew uninstall --cask huddle-eye          # --zap을 붙이면 설정도 지움
```

Homebrew 없이 설치했다면 `rm -rf "/Applications/Huddle Eye.app"`, 설정까지 지우려면 `defaults delete me.tehokang.huddle-eye`.

## 동작 원리

![Huddle Eye 구조: 슬랙 허들 창을 macOS 접근성 API로 읽고, 사람별 발언 시간을 계산해 HUD 창에 보여 줍니다. 모든 처리는 내 맥 안에서 이루어집니다.](docs/assets/architecture.svg)

슬랙은 Electron 앱입니다. Huddle Eye는 슬랙의 접근성 정보를 켠 뒤, 허들 창의 참가자 타일과 「지금 말하는 중」 표시를 읽습니다. 0.25초마다 말하는 중으로 표시된 사람에게 지나간 시간을 더합니다. 허들이 없을 때는 2초마다만 확인합니다.

그림의 탐색용 버전은 [docs/architecture/architecture.html](docs/architecture/architecture.html)에 있습니다.

## 소스에서 빌드

Xcode 명령줄 도구가 필요합니다(`xcode-select --install`).

```bash
git clone https://github.com/tehokang/slack-huddle-eye.git
cd slack-huddle-eye
scripts/bundle.sh release
open "build/Huddle Eye.app"
```

앱 묶음 없이 바로 실행하려면:

```bash
swift run -c release HuddleEye
```

이 경우 실행한 터미널 앱에 손쉬운 사용 권한을 묻습니다. 다시 빌드하면 macOS가 권한을 다시 물을 수 있습니다.

## 문제 해결

탐색 모드를 실행합니다. HUD 없이, 앱이 슬랙에서 읽은 내용을 15초 동안 출력합니다. 실행한 터미널 앱에 손쉬운 사용 권한이 있어야 하고, 출력에는 참가자 이름이 들어 있습니다.

```bash
"/Applications/Huddle Eye.app/Contents/MacOS/HuddleEye" --probe
```

- 권한 없음: 손쉬운 사용에서 Huddle Eye를 허용한 뒤 다시 실행합니다.
- 허들 중인데 타일을 읽지 못한다고 나옴: 슬랙 업데이트로 창 구조가 바뀌었을 수 있습니다. 슬랙 버전과 출력 내용을, 이름을 지우고 이슈로 알려 주세요.
- HUD가 안 보임: 허들 창이 열려 있을 때만 나타납니다. 슬랙 사이드바의 작은 허들 조작부만으로는 나타나지 않습니다. 허들 창이 열려 있는데도 안 보이면 메뉴 막대 아이콘에서 **HUD 보이기**를 누릅니다.
- HUD 스크린샷이 안 찍힘: 설정에서 「화면 공유에서 숨기기」를 끄고 찍은 뒤 다시 켭니다.
- 말하지 않는데 내 시간이 올라감: 음소거하지 않은 마이크가 잡음을 잡으면 슬랙이 말하는 중으로 표시합니다. 음소거하거나 설정에서 「짧은 소리 무시」를 늘립니다.

## 한계

- 내 맥의 슬랙 데스크톱 앱을 읽는 방식이라 HUD는 실행한 사람에게만 보입니다. 다른 팀원도 보려면 각자 실행합니다.
- 슬랙이 허들 창에 쓰는 내부 이름에 의존합니다. 슬랙 업데이트로 동작하지 않을 수 있습니다.
- 「화면 공유에서 숨김」은 macOS 버전이나 캡처 방식에 따라 듣지 않을 수 있습니다.
- 슬랙 언어가 한국어나 영어가 아니면 참가자 이름이 원문 그대로 보일 수 있습니다.
- 실행 중에는 슬랙이 접근성 정보를 계속 만들어 조금 무거워질 수 있습니다.
- 혼자 연 허들에서 측정한 값(Slack 4.47.65, macOS 26.3): 앱 CPU 약 1%, 메모리 약 53MB.

## 개인정보

발언 시간은 내 맥 안에서만 계산합니다. 저장하지 않고 어디로도 보내지 않습니다. Huddle Eye는 네트워크에 연결하지 않으며 음성을 녹음하지 않습니다.

## 고지

Huddle Eye는 Slack의 공식 제품이 아니며 Slack Technologies(Salesforce)와 관계가 없습니다. Slack은 해당 회사의 상표입니다. 슬랙 업데이트로 동작하지 않을 수 있습니다. 보증 없이 있는 그대로 제공합니다.

## 라이선스

[MIT](LICENSE) © 2026 Teho Kang
