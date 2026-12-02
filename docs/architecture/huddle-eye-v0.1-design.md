---
title: Huddle Eye 0.1 설계 (첫 공개판)
status: 설계 확정
updated: 2026-11-30
---

# Huddle Eye 0.1 설계

`scrum-monitor-design.md`의 동작 규칙을 그대로 잇고, 공개 배포에 필요한 것을 더한다. 두 문서가 다르면 이 문서가 우선이다.

## 확정한 것

- 앱 이름 `Huddle Eye`, 번들 ID `me.tehokang.huddle-eye`, 버전 `0.1.0`. 저장소 이름은 `slack-huddle-eye` 그대로다.
- macOS 13 이상 전용 네이티브 앱. 윈도우·리눅스는 범위 밖이다.
- 배포는 GitHub Releases와 Homebrew Cask. Mac App Store는 쓰지 않는다(샌드박스 불가).
- 화면 언어는 한국어와 영어. 시스템 언어를 따르고, 한국어가 아니면 영어다.
- 자동 업데이트는 넣지 않는다.

## 개명

| 전 | 후 |
| --- | --- |
| 패키지 `ScrumMonitor` | `HuddleEye` |
| 타깃 `ScrumMonitorCore` | `HuddleEyeCore` |
| 타깃 `ScrumMonitor` | `HuddleEye` |
| 테스트 `ScrumMonitorCoreTests` | `HuddleEyeCoreTests` |
| 큐 이름 `scrum-monitor.reader` | `huddle-eye.reader` |

`UserDefaults` 키는 새로 정한다. 옛 값은 옮기지 않는다(공개 전이라 사용자가 없다).

## 기능

### 설정 (`Settings`, Core의 순수 값 형식)

| 항목 | 값 | 기본 |
| --- | --- | --- |
| 발언 제한 `limit` | 10초~60분, 분·초 직접 입력 | 2분 |
| 회의 목표 시간 `meetingGoal` | 끔 또는 1~180분 | 15분 |
| 짧은 소리 무시 `minSpeech` | 끔 / 0.1~10초(0.1초 단위) | 0.5초 |
| 다시 들어오면 `rejoinMode` (0.1.3) | 5분 안이면 이어서 / 항상 처음부터 / 항상 이어서. 이어서 셀 때 「5분 안」은 나가 있던 시간도 회의 시간에 넣는다 | 5분 안이면 이어서 |
| 목록 표시 `listMode` | 전체 / 말한 사람만 / 지금 말하는 사람만 | 전체 |
| 발언 비율 막대 `showShare` | 켬 / 끔 | 켬 |
| 글자 크기 `textScale` (0.1.4) | 1.0~2.5배(10% 단위) | 1.0 |
| 초과 시 깜빡임 `alertFlash` | 켬 / 끔 | 켬 |
| 초과 시 소리 `alertSound` | 켬 / 끔 | 끔 |
| 화면 공유에서 숨김 `hideFromCapture` | 켬 / 끔 | 켬 |
| 로그인 시 실행 | 켬 / 끔 | 끔 |

- 저장은 앱 타깃의 `SettingsStore`가 `UserDefaults`로 한다. 범위를 벗어난 저장값은 기본값으로 돌린다.
- 로그인 시 실행은 저장하지 않고 `SMAppService.mainApp.status`를 그대로 읽고 쓴다. `.app` 묶음으로 실행한 것이 아니면 이 항목을 비활성으로 보여 준다.
- 설정 창은 SwiftUI `Form`이다. 메뉴 막대 「설정…」(⌘,)으로 열고, 첫 실행 때 한 번 자동으로 연다. 바꾸면 바로 반영한다.
- 메뉴 막대의 기존 「제한 시간」 하위 메뉴는 없앤다. 메뉴는 「시간 초기화」, 「요약 복사」, 「설정…」, 「종료」다.

### 짧은 소리 무시

- 어떤 사람의 발언 표시가 켜지면 그 구간을 「보류」로 쌓는다. 보류 길이가 `minSpeech`에 닿으면 발언으로 인정하고 보류분을 누적 시간에 한꺼번에 더한다. 그 뒤로는 표시가 꺼질 때까지 바로바로 더한다.
- 인정 전에 표시가 꺼지면 보류분을 버린다.
- 인정 전에는 그 사람을 「말하는 중」으로 보지 않는다. 맨 윗줄과 처음 말한 순서에도 인정된 뒤에 반영한다.
- `minSpeech`가 0이면 지금과 똑같이 동작한다.

### 회의 전체 시간

- 허들이 `active`인 동안의 경과 시간을 쌓는다. 발언 시간과 같은 규칙으로 1초 넘는 간격은 버린다. 새 허들과 「시간 초기화」에서 0으로 돌린다.
- HUD 맨 아랫줄에 `회의 07:42 / 15:00`으로 보여 준다. 목표의 75%부터 노랑, 넘으면 빨강이다. 목표가 「끔」이면 경과 시간만 보여 준다.

### 발언 비율

- 사람별 누적 시간을 전체 발언 시간 합으로 나눈 값이다. 합이 0이면 모두 0이다.
- HUD의 각 줄 아래에 얇은 막대로 그리고, 요약에는 백분율로 적는다.

### 초과 알림

- 한 사람의 누적 시간이 제한을 처음 넘는 순간 한 번 알린다. 같은 허들에서 같은 사람은 다시 알리지 않는다. 초기화나 새 허들 뒤에는 다시 알릴 수 있다.
- 깜빡임은 그 사람 줄을 약 1.5초 동안 깜빡인다. 소리는 시스템 소리 하나를 낸다.
- Core는 `ingest`가 「이번에 새로 초과한 사람 ID」를 돌려주는 것까지만 한다.

### 화면 공유에서 숨김

- HUD 창의 `sharingType`을 `.none`으로 둔다. 끄면 `.readOnly`다.
- macOS 15 이후 일부 화면 캡처 경로에서는 이 값이 무시된다는 보고가 있다. 실제 허들 화면 공유에서 확인하기 전까지 README에는 「지원」이 아니라 「시도」로 적는다.

### 요약 복사

- 메뉴 막대 「요약 복사」가 지금 기록을 텍스트로 클립보드에 넣는다. 기록이 없으면 비활성이다.
- 형식(한국어 예):

  ```
  허들 요약 · 총 12:34
  홍길동  2:10 (31%) 초과
  김철수  1:45 (25%)
  ```

- 글 만들기는 Core의 순수 함수로 두고, 문구는 인자로 받는다.

### 목록 표시

- 「전체」는 지금과 같다. 「말한 사람만」은 누적 시간이 0인 사람을 뺀다. 「지금 말하는 사람만」은 맨 윗줄만 보여 준다. 회의 전체 시간 줄은 어느 방식에서나 보여 준다.

## 다국어

- 외부 자원 묶음 없이 코드 안의 표로 한다. `Strings.swift`에 키별 한국어·영어 문구를 두고, `Locale.preferredLanguages` 첫 값이 `ko`로 시작하면 한국어, 아니면 영어를 고른다. `swift run`과 `.app` 양쪽에서 똑같이 동작한다.
- 화면에 나오는 문구는 모두 이 표를 거친다. Core에는 문구를 두지 않는다.
- 참가자 이름: `HuddleTileParser`가 언어별 틀을 차례로 떼어 본다. 한국어 `{이름}의 프로필 보기`는 실측했다. 영어 `View {name}’s profile`(곧은 따옴표 포함)은 **추정**이라 영어 슬랙에서 실측해야 한다. 어느 틀에도 맞지 않으면 원문을 쓴다.

## 대기 중 부하

- 허들이 없을 때(`idle`)는 읽기 주기를 0.25초에서 2초로 늦춘다. 허들을 찾으면 0.25초로 돌아온다. `HuddleReader` 안의 2초 탐색 제한은 그대로 둔다.
- 슬랙이 실행 중이 아니면 접근성 호출을 하지 않는다(지금도 그렇다).
- 창 제목만으로 허들 창을 가려 창 전체 탐색을 없애는 방법은 실측이 필요해 0.1에서는 하지 않는다.

## 앱 묶음

- Xcode 프로젝트 없이 SwiftPM과 스크립트로 묶는다.
- `Resources/Info.plist`: `CFBundleIdentifier`, `CFBundleName`·`CFBundleDisplayName`(`Huddle Eye`), `CFBundleExecutable`(`HuddleEye`), `CFBundleShortVersionString`(`0.1.0`), `CFBundleVersion`, `LSMinimumSystemVersion`(`13.0`), `LSUIElement`(`true`), `CFBundleIconFile`, `NSHighResolutionCapable`, `LSApplicationCategoryType`(`public.app-category.productivity`).
- `Resources/HuddleEye.icns`: `scripts/make-icon.swift`가 그려서 만든다(눈 모양과 시계 바늘을 합친 단순한 표지). 메뉴 막대 아이콘은 SF Symbol 템플릿 이미지로 바꾼다.
- `scripts/bundle.sh [debug|release]`: 빌드하고 `build/Huddle Eye.app`을 만든다. 환경 변수 `SIGN_IDENTITY`가 있으면 그 인증서와 hardened runtime(`--options runtime`)으로, 없으면 임시 서명(`-`)으로 서명한다.
- `main.swift`는 `--probe`를 그대로 지원한다.

## 배포

- `scripts/release.sh <버전>`: `bundle.sh release`(Developer ID 서명) → `ditto`로 zip → `notarytool submit --wait` → `stapler staple` → 다시 zip → SHA-256 출력. GitHub Release 올리기는 `--publish`를 줬을 때만 한다.
- 공증은 App Store Connect API 키로 한다. 키 경로·키 ID·발급자 ID는 환경 변수로 받고 저장소에 넣지 않는다.
- Homebrew는 별도 탭 저장소의 cask로 한다. 비공개 저장소의 릴리스는 내려받을 수 없으므로 cask 파일은 `packaging/homebrew/huddle-eye.rb`에 틀만 두고 공개 전환 때 탭에 올린다.

## 문서와 그림

- `README.md`는 영어, `README.ko.md`는 한국어다. 내려받아 설치하는 사람 기준으로 쓴다: 무엇인지, 화면, 설치, 권한 허용, 설정, 동작 원리 그림, 한계, 고지.
- 고지: Slack의 공식 제품이 아니며 Slack Technologies와 관계없다. 슬랙 내부 화면 구조에 의존하므로 슬랙 업데이트로 동작하지 않을 수 있다. 발언 시간은 기기 안에서만 계산하고 어디에도 보내거나 저장하지 않는다.
- 아키텍처 그림: archify로 만들고 `docs/assets/architecture.svg`(밝은·어두운 배경 모두에서 읽힘)로 내보내 README에 넣는다.
- 랜딩 페이지: `docs/index.html` 한 장. 소개, 그림, 설치 방법, 한/영 전환. 공개 전환 때 GitHub Pages(`/docs`)로 켠다.
- 라이선스는 MIT다.
- `docs/implementation/scrum-monitor-plan.md`와 `HANDOVER.md`는 공개 전에 지운다.

## 검증

- Core 단위 테스트: 기존 20개 유지, 그리고 짧은 소리 무시(인정·버림·소급), 회의 전체 시간, 발언 비율, 새 초과 통지(한 번만), 목록 표시, 요약 글, 설정 범위 보정, 영어 이름 틀.
- `swift build -c release`와 `scripts/bundle.sh release`가 통과하고, 묶은 앱이 실행돼 메뉴 막대 아이콘과 설정 창이 뜬다.
- 실제 허들 확인(사용자 필요): 묶은 앱의 손쉬운 사용 권한, HUD 표시, 초과 알림, 화면 공유에서 숨김, 영어 슬랙의 이름.
