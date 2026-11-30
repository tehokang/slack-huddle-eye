import AppKit
import ApplicationServices
import HuddleEyeCore

/// 접근성 API로 슬랙 허들 창을 읽는다. 동기 호출이므로 메인 스레드 밖에서 쓴다.
final class HuddleReader {
  static let slackBundleID = "com.tinyspeck.slackmacgap"
  /// 허들 영역을 못 찾았을 때 창 전체를 다시 훑는 최소 간격.
  private static let searchInterval: TimeInterval = 2.0
  /// 대기 중 읽기 주기도 2초라서, 타이머가 조금 일찍 와도 탐색을 건너뛰지 않게 둔 여유.
  private static let searchTolerance: TimeInterval = 0.05
  private static let maxDepth = 60

  private var enabledPID: pid_t?
  private var huddleRoot: AXUIElement?
  private var huddleWindow: AXUIElement?
  private var lastSearch: TimeInterval = -.infinity

  func read() -> HuddleSnapshot {
    guard AXIsProcessTrusted() else { return .noPermission }
    guard let slack = NSRunningApplication.runningApplications(withBundleIdentifier: Self.slackBundleID).first else {
      forgetHuddle()
      return .noHuddle
    }
    let pid = slack.processIdentifier
    let app = AXUIElementCreateApplication(pid)
    if enabledPID != pid {
      // Electron 앱은 이 값을 켜야 창 내부 요소를 내준다.
      AXUIElementSetMessagingTimeout(app, 0.5)
      AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
      enabledPID = pid
      forgetHuddle()
    }

    if let root = huddleRoot, !classList(root).contains(HuddleTileParser.huddleRootClass) {
      forgetHuddle()
    }
    if huddleRoot == nil { locateHuddle(in: app) }
    guard let root = huddleRoot, let window = huddleWindow else { return .noHuddle }

    var tiles = readTiles(under: root)
    if tiles.participants.isEmpty {
      // 공유 화면을 크게 보면 타일이 허들 영역 밖 옆 칸에 있다. 같은 창에서 격자를 찾아 읽는다.
      var budget = 1000
      if let grid = find(HuddleTileParser.gridClass, in: window, depth: 0, budget: &budget) {
        tiles = readTiles(under: grid)
      }
    }
    guard !tiles.participants.isEmpty else {
      var budget = 500
      let expandedShare = find(HuddleTileParser.expandedShareClass, in: root, depth: 0, budget: &budget)
      return expandedShare == nil ? .unreadable : .speakersHidden(windowFrame: frame(of: window) ?? .zero)
    }
    return .active(
      participants: tiles.participants,
      speakingIDs: tiles.speaking,
      windowFrame: frame(of: window) ?? .zero
    )
  }

  // MARK: - 허들 영역 찾기

  private func forgetHuddle() {
    huddleRoot = nil
    huddleWindow = nil
  }

  private func locateHuddle(in app: AXUIElement) {
    let now = ProcessInfo.processInfo.systemUptime
    guard now - lastSearch >= Self.searchInterval - Self.searchTolerance else { return }
    lastSearch = now
    for window in elements(app, kAXWindowsAttribute) {
      var budget = 6000
      if let root = find(HuddleTileParser.huddleRootClass, in: window, depth: 0, budget: &budget) {
        huddleRoot = root
        huddleWindow = window
        return
      }
    }
  }

  private func find(_ className: String, in element: AXUIElement, depth: Int, budget: inout Int) -> AXUIElement? {
    guard depth <= Self.maxDepth, budget > 0 else { return nil }
    budget -= 1
    if classList(element).contains(className) { return element }
    for child in elements(element, kAXChildrenAttribute) {
      if let found = find(className, in: child, depth: depth + 1, budget: &budget) { return found }
    }
    return nil
  }

  // MARK: - 타일 읽기

  private func readTiles(under root: AXUIElement) -> (participants: [Participant], speaking: Set<String>) {
    var participants: [Participant] = []
    var speaking: Set<String> = []
    var budget = 3000
    forEachTile(in: root, depth: 0, budget: &budget) { tile in
      let parsed = HuddleTileParser.participant(
        domIdentifier: string(tile, "AXDOMIdentifier"),
        description: string(tile, kAXDescriptionAttribute)
      )
      guard let participant = parsed else { return }
      // 같은 타일이 행 쪽과 열 쪽에 두 번 나오므로 ID로 중복을 없앤다.
      if !participants.contains(where: { $0.id == participant.id }) { participants.append(participant) }
      var tileBudget = 200
      if find(HuddleTileParser.activeSpeakerClass, in: tile, depth: 0, budget: &tileBudget) != nil {
        speaking.insert(participant.id)
      }
    }
    return (participants, speaking)
  }

  private func forEachTile(in element: AXUIElement, depth: Int, budget: inout Int, _ body: (AXUIElement) -> Void) {
    guard depth <= Self.maxDepth, budget > 0 else { return }
    budget -= 1
    if classList(element).contains(HuddleTileParser.tileClass) {
      body(element)
      return
    }
    for child in elements(element, kAXChildrenAttribute) {
      forEachTile(in: child, depth: depth + 1, budget: &budget, body)
    }
  }

  // MARK: - 접근성 속성 읽기

  private func value(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
    var result: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, attribute as CFString, &result) == .success else { return nil }
    return result
  }

  private func string(_ element: AXUIElement, _ attribute: String) -> String? {
    value(element, attribute) as? String
  }

  private func classList(_ element: AXUIElement) -> [String] {
    value(element, "AXDOMClassList") as? [String] ?? []
  }

  private func elements(_ element: AXUIElement, _ attribute: String) -> [AXUIElement] {
    value(element, attribute) as? [AXUIElement] ?? []
  }

  /// 창 위치와 크기. 접근성 좌표(주 화면 왼쪽 위가 원점)다.
  private func frame(of window: AXUIElement) -> CGRect? {
    guard let positionRef = value(window, kAXPositionAttribute), let sizeRef = value(window, kAXSizeAttribute),
      CFGetTypeID(positionRef) == AXValueGetTypeID(), CFGetTypeID(sizeRef) == AXValueGetTypeID()
    else { return nil }
    var origin = CGPoint.zero
    var size = CGSize.zero
    AXValueGetValue(positionRef as! AXValue, .cgPoint, &origin)
    AXValueGetValue(sizeRef as! AXValue, .cgSize, &size)
    return CGRect(origin: origin, size: size)
  }
}
