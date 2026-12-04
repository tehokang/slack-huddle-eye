import Foundation

/// 화면 문구의 한국어·영어 표. 시스템 첫 언어가 한국어면 한국어, 아니면 영어다.
enum Strings {
  static let isKorean = Locale.preferredLanguages.first?.lowercased().hasPrefix("ko") ?? false

  enum Key: CaseIterable {
    // 메뉴
    case bringHUD, resetTimes, copySummary, settingsMenu, quit
    case editMenu, cut, copy, paste, selectAll, windowMenu, closeWindow
    // HUD
    case needPermission, permissionHint, openSystemSettings
    case noHuddleNow, noHuddleHint
    case unreadable, unreadableHint, speakersHidden, speakersHiddenHint, noSpeechYet, over, meeting
    // 요약
    case summaryTitle, summaryTotal
    // 설정 창
    case settingsTitle, sectionTime, limit, minutesUnit, secondsUnit, meetingGoal, off
    case minSpeech
    case rejoinMode, rejoinResumeIfSoon, rejoinAlwaysReset, rejoinAlwaysResume, rejoinHint
    case sectionDisplay, listMode, listAll, listSpokenOnly, listCurrentOnly, showShare, textSize
    case hideFromCapture, hideFromCaptureHint
    case sectionAlerts, alertFlash, alertSound
    case sectionGeneral, launchAtLogin, launchUnavailable, launchNeedsApproval, launchFailed
    // --probe
    case probeNoPermission, probeNoHuddle, probeUnreadable, probeSpeakersHidden, probeActive
  }

  static func text(_ key: Key) -> String {
    let pair = entry(key)
    return isKorean ? pair.ko : pair.en
  }

  /// `%@` 자리에 값을 넣는다.
  static func text(_ key: Key, _ value: String) -> String {
    text(key).replacingOccurrences(of: "%@", with: value)
  }

  private static func entry(_ key: Key) -> (ko: String, en: String) {
    switch key {
    case .bringHUD: return ("HUD 보이기", "Show HUD")
    case .noHuddleNow: return ("지금은 허들이 없어요", "No huddle right now")
    case .noHuddleHint:
      return ("허들 창을 열면 그 위에 나타나요.", "It appears above the huddle window when you open one.")
    case .resetTimes: return ("시간 초기화", "Reset Times")
    case .copySummary: return ("요약 복사", "Copy Summary")
    case .settingsMenu: return ("설정…", "Settings…")
    case .quit: return ("종료", "Quit")
    case .editMenu: return ("편집", "Edit")
    case .cut: return ("오려두기", "Cut")
    case .copy: return ("복사하기", "Copy")
    case .paste: return ("붙여넣기", "Paste")
    case .selectAll: return ("전체 선택", "Select All")
    case .windowMenu: return ("윈도우", "Window")
    case .closeWindow: return ("닫기", "Close")
    case .needPermission: return ("손쉬운 사용 권한이 필요해요", "Accessibility permission needed")
    case .permissionHint: return ("허용한 뒤에는 자동으로 시작돼요.", "It starts on its own once allowed.")
    case .openSystemSettings: return ("설정 열기", "Open Settings")
    case .unreadable: return ("발언자를 읽지 못함", "Can't read speakers")
    case .unreadableHint: return ("Slack 화면 구조가 바뀌었을 수 있어요.", "Slack's layout may have changed.")
    case .speakersHidden: return ("공유 화면을 크게 보는 중", "Viewing shared screen")
    case .speakersHiddenHint:
      return ("이 보기에는 발언자가 없어 발언 시간을 멈췄어요.", "Speakers aren't shown here, so talk time is paused.")
    case .noSpeechYet: return ("아직 발언 없음", "No one has spoken yet")
    case .over: return ("초과", "Over")
    case .meeting: return ("회의", "Meeting")
    case .summaryTitle: return ("허들 요약", "Huddle summary")
    case .summaryTotal: return ("총", "total")
    case .settingsTitle: return ("Huddle Eye 설정", "Huddle Eye Settings")
    case .sectionTime: return ("시간", "Time")
    case .limit: return ("발언 제한", "Speaking limit")
    case .minutesUnit: return ("분", "min")
    case .secondsUnit: return ("초", "sec")
    case .meetingGoal: return ("회의 목표 시간", "Meeting goal")
    case .off: return ("끔", "Off")
    case .minSpeech: return ("짧은 소리 무시", "Ignore short sounds")
    case .rejoinMode: return ("허들에 다시 들어오면", "When you rejoin a huddle")
    case .rejoinResumeIfSoon: return ("5분 안이면 이어서", "Continue if within 5 min")
    case .rejoinAlwaysReset: return ("항상 처음부터", "Always start over")
    case .rejoinAlwaysResume: return ("항상 이어서", "Always continue")
    case .rejoinHint:
      return ("나가 있는 동안의 발언은 셀 수 없어요.", "Talk while you are away can't be counted.")
    case .sectionDisplay: return ("표시", "Display")
    case .listMode: return ("목록 표시", "List shows")
    case .listAll: return ("전체", "Everyone")
    case .listSpokenOnly: return ("말한 사람만", "Only people who spoke")
    case .listCurrentOnly: return ("지금 말하는 사람만", "Only the current speaker")
    case .showShare: return ("발언 비율 막대", "Speaking share bars")
    case .textSize: return ("글자 크기", "Text size")
    case .hideFromCapture: return ("화면 공유에서 숨기기", "Hide from screen sharing")
    case .hideFromCaptureHint:
      return ("일부 화면 캡처 방식에서는 보일 수 있어요.", "Some capture methods may still show it.")
    case .sectionAlerts: return ("제한 초과 알림", "Over-limit alerts")
    case .alertFlash: return ("줄 깜빡임", "Flash the row")
    case .alertSound: return ("소리", "Play a sound")
    case .sectionGeneral: return ("일반", "General")
    case .launchAtLogin: return ("로그인 시 실행", "Launch at login")
    case .launchUnavailable:
      return ("앱(.app)으로 실행할 때만 쓸 수 있어요.", "Available only when running as an app (.app).")
    case .launchNeedsApproval:
      return ("시스템 설정 > 일반 > 로그인 항목에서 허용해 주세요.", "Allow it in System Settings > General > Login Items.")
    case .launchFailed: return ("로그인 항목을 바꾸지 못했어요.", "Couldn't change the login item.")
    case .probeNoPermission: return ("권한 없음", "no permission")
    case .probeNoHuddle: return ("허들 없음", "no huddle")
    case .probeUnreadable: return ("타일을 읽지 못함", "tiles unreadable")
    case .probeSpeakersHidden: return ("공유 화면 크게 보기(타일 없음)", "expanded screen share (no tiles)")
    case .probeActive: return ("참가자 %@명", "%@ participants")
    }
  }
}
