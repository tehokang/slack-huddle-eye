[English](README.md) · **한국어**

# Huddle Eye

슬랙 허들 창 위에 사람별 발언 시간을 보여 주는 macOS 메뉴 막대 앱입니다.

<!-- 화면 캡처 자리: docs/assets/screenshot.png -->

> **AI 에이전트라면**: Huddle Eye 설치나 설정을 부탁받았다면 [docs/agent-install.md](docs/agent-install.md)([raw](https://raw.githubusercontent.com/tehokang/slack-huddle-eye/main/docs/agent-install.md), 영어)를 위에서부터 차례로 따르세요. 실행할 명령, 확인 방법, 설정 키가 모두 들어 있습니다. 먼저 지킬 두 가지: 손쉬운 사용 권한을 직접 켜려 하지 말 것(사용자만 켤 수 있습니다), `sudo`를 쓰지 말 것.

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

## 설치

macOS 13 이상이 필요합니다.

**Homebrew**

```bash
brew install --cask tehokang/tap/huddle-eye
```

**AI 에이전트에게 맡기기**

Claude Code, Codex, Cursor 같은 코딩 에이전트에 아래 문장을 붙여 넣습니다.

```text
Install Huddle Eye on this Mac. Follow https://raw.githubusercontent.com/tehokang/slack-huddle-eye/main/docs/agent-install.md step by step, and tell me which steps I have to do myself.
```

저장소 주소(`https://github.com/tehokang/slack-huddle-eye`)만 줘도 됩니다. 이 페이지 맨 위의 안내가 에이전트를 안내서로 보냅니다.

안내서는 [docs/agent-install.md](docs/agent-install.md)입니다(영어). 에이전트가 설치와 실행까지 하고, 손쉬운 사용 권한은 직접 켜야 합니다.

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

| 항목 | 값 | 기본 |
| --- | --- | --- |
| 발언 제한 | 10초 ~ 60분 | 2분 |
| 회의 목표 시간 | 끔, 또는 1 ~ 180분 | 15분 |
| 짧은 소리 무시 | 끔, 또는 0.1초~10초 | 0.5초 |
| 허들에 다시 들어오면 | 5분 안이면 이어서, 항상 처음부터, 항상 이어서 | 5분 안이면 이어서 |
| 목록 표시 | 전체, 말한 사람만, 지금 말하는 사람만 | 전체 |
| 발언 비율 막대 | 켬 / 끔 | 켬 |
| 글자 크기 | 100%~250% | 100% |
| 초과 시 깜빡임 | 켬 / 끔 | 켬 |
| 초과 시 소리 | 켬 / 끔 | 끔 |
| 화면 공유에서 숨김 | 켬 / 끔 | 켬 |
| 로그인 시 실행 | 켬 / 끔 | 끔 |

메뉴의 다른 항목: **HUD 보이기**(HUD를 기본 자리로 다시 불러옵니다), **시간 초기화**, **요약 복사**, **종료**.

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

탐색 모드를 실행합니다. HUD 없이, 앱이 슬랙에서 읽은 내용을 15초 동안 출력합니다.

```bash
"/Applications/Huddle Eye.app/Contents/MacOS/HuddleEye" --probe
```

- 권한 없음: 손쉬운 사용에서 Huddle Eye를 허용한 뒤 다시 실행합니다.
- 허들 중인데 타일을 읽지 못한다고 나옴: 슬랙 업데이트로 창 구조가 바뀌었을 수 있습니다. 슬랙 버전과 출력 내용을 적어 이슈로 알려 주세요.
- HUD가 안 보임: 허들 창이 열려 있을 때만 나타납니다. 허들 창이 열려 있는데도 안 보이면 메뉴 막대 아이콘에서 **HUD 보이기**를 누릅니다.
- HUD 스크린샷이 안 찍힘: 설정에서 「화면 공유에서 숨기기」를 끄고 찍은 뒤 다시 켭니다.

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
