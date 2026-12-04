import AppKit
import ApplicationServices
import Combine
import HuddleEyeCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
  private static let activeInterval: TimeInterval = 0.25
  /// 허들이 없을 때는 천천히 읽어 대기 중 부하를 줄인다.
  private static let idleInterval: TimeInterval = 2.0
  private static let alertSoundName = "Glass"
  private static let idleNoticeDuration: TimeInterval = 3

  private let reader = HuddleReader()
  private let model = HUDModel()
  private let store = SettingsStore()
  private lazy var tracker = SpeakerTimeTracker(
    limit: store.settings.limit, minSpeech: store.settings.minSpeech, rejoinMode: store.settings.rejoinMode
  )
  private var hud: HUDPanelController?
  private var settingsWindow: SettingsWindowController?
  private var statusItem: NSStatusItem?
  private let readQueue = DispatchQueue(label: "huddle-eye.reader")
  private var timer: DispatchSourceTimer?
  private var readInterval = AppDelegate.idleInterval
  private var subscriptions: Set<AnyCancellable> = []

  func applicationDidFinishLaunching(_ notification: Notification) {
    // 권한이 없으면 시스템 안내 창을 한 번 띄운다.
    let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
    _ = AXIsProcessTrustedWithOptions(options)

    let hud = HUDPanelController(model: model) { [weak self] in self?.showSettings() }
    hud.setHiddenFromCapture(store.settings.hideFromCapture)
    hud.contextMenu = makeActionMenu()
    self.hud = hud
    buildMainMenu()
    buildStatusMenu()
    store.$settings
      .dropFirst()
      .sink { [weak self] settings in self?.apply(settings) }
      .store(in: &subscriptions)
    startReading()

    if store.consumeFirstLaunch() { showSettings() }
  }

  // MARK: - 읽기

  private func startReading() {
    let timer = DispatchSource.makeTimerSource(queue: readQueue)
    timer.schedule(deadline: .now(), repeating: readInterval)
    timer.setEventHandler { [weak self] in
      guard let self else { return }
      let snapshot = self.reader.read()
      // 잠자기 시간도 흐르는 시계를 쓴다. 덮개를 닫았다 연 뒤의 허들을 "곧 돌아온 것"으로 잘못 보지 않기 위해서다.
      let now = TimeInterval(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1_000_000_000
      DispatchQueue.main.async { self.apply(snapshot, at: now) }
    }
    timer.resume()
    self.timer = timer
  }

  private func apply(_ snapshot: HuddleSnapshot, at now: TimeInterval) {
    let newlyOver = tracker.ingest(snapshot, at: now)
    if !newlyOver.isEmpty { alert(newlyOver) }
    render()
    adjustReadInterval()
  }

  private func adjustReadInterval() {
    let wanted = tracker.status == .idle ? Self.idleInterval : Self.activeInterval
    guard wanted != readInterval, let timer else { return }
    readInterval = wanted
    readQueue.async { timer.schedule(deadline: .now() + wanted, repeating: wanted) }
  }

  private func render() {
    model.apply(tracker, settings: store.settings)
    updateHUD()
  }

  private func updateHUD() {
    hud?.update(visible: tracker.status != .idle || model.idleNotice, huddleFrame: tracker.windowFrame)
  }

  private func alert(_ ids: Set<String>) {
    if store.settings.alertFlash { model.flash(ids) }
    if store.settings.alertSound { NSSound(named: Self.alertSoundName)?.play() }
  }

  /// store.$settings는 값이 바뀌기 직전에 알리므로 넘어온 값을 쓴다.
  private func apply(_ settings: Settings) {
    tracker.limit = settings.limit
    tracker.minSpeech = settings.minSpeech
    tracker.rejoinMode = settings.rejoinMode
    hud?.setHiddenFromCapture(settings.hideFromCapture)
    model.apply(tracker, settings: settings)
    updateHUD()
  }

  // MARK: - 메뉴

  private func buildStatusMenu() {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let image = NSImage(systemSymbolName: "eye", accessibilityDescription: "Huddle Eye")
    image?.isTemplate = true
    item.button?.image = image
    item.button?.toolTip = "Huddle Eye"

    item.menu = makeActionMenu()
    statusItem = item
  }

  /// 메뉴 막대 아이콘과 HUD 오른쪽 클릭이 같은 항목을 쓴다.
  private func makeActionMenu() -> NSMenu {
    let menu = NSMenu()
    menu.addItem(withTitle: Strings.text(.bringHUD), action: #selector(bringHUD), keyEquivalent: "").target = self
    menu.addItem(.separator())
    menu.addItem(withTitle: Strings.text(.resetTimes), action: #selector(resetTimes), keyEquivalent: "").target = self
    menu.addItem(withTitle: Strings.text(.copySummary), action: #selector(copySummary), keyEquivalent: "").target =
      self
    menu.addItem(.separator())
    menu.addItem(withTitle: Strings.text(.settingsMenu), action: #selector(showSettings), keyEquivalent: ",").target =
      self
    menu.addItem(.separator())
    menu.addItem(withTitle: Strings.text(.quit), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    return menu
  }

  /// 메뉴 막대에 보이지 않지만, 설정 창에서 ⌘, ⌘W ⌘Q와 글자 편집 단축키가 듣게 한다.
  private func buildMainMenu() {
    let main = NSMenu()

    let appMenu = NSMenu()
    appMenu.addItem(withTitle: Strings.text(.settingsMenu), action: #selector(showSettings), keyEquivalent: ",").target =
      self
    appMenu.addItem(.separator())
    appMenu.addItem(withTitle: Strings.text(.quit), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    main.addItem(submenu: appMenu, title: "Huddle Eye")

    let editMenu = NSMenu(title: Strings.text(.editMenu))
    editMenu.addItem(withTitle: Strings.text(.cut), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
    editMenu.addItem(withTitle: Strings.text(.copy), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
    editMenu.addItem(withTitle: Strings.text(.paste), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    editMenu.addItem(withTitle: Strings.text(.selectAll), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    main.addItem(submenu: editMenu, title: Strings.text(.editMenu))

    let windowMenu = NSMenu(title: Strings.text(.windowMenu))
    windowMenu.addItem(withTitle: Strings.text(.closeWindow), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    main.addItem(submenu: windowMenu, title: Strings.text(.windowMenu))

    NSApp.mainMenu = main
  }

  func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
    if menuItem.action == #selector(copySummary) { return !tracker.rows.isEmpty }
    return true
  }

  /// HUD를 기본 자리(허들 창 위쪽 가운데)로 다시 불러온다. 허들이 없으면 그 사실을 잠깐 보여 준다.
  @objc private func bringHUD() {
    hud?.resetPosition()
    if tracker.status == .idle {
      model.idleNotice = true
      DispatchQueue.main.asyncAfter(deadline: .now() + Self.idleNoticeDuration) { [weak self] in
        self?.model.idleNotice = false
        self?.render()
      }
    }
    render()
    // 방금 바꾼 내용이 그려진 뒤의 크기로 한 번 더 맞춘다.
    DispatchQueue.main.async { [weak self] in self?.render() }
  }

  @objc private func resetTimes() {
    tracker.reset()
    model.clearFlashing()
    render()
  }

  @objc private func copySummary() {
    let labels = SummaryLabels(
      title: Strings.text(.summaryTitle), total: Strings.text(.summaryTotal), over: Strings.text(.over)
    )
    guard
      let text = Summary.text(
        rows: tracker.rows, meetingSeconds: tracker.meetingSeconds, limit: tracker.limit, labels: labels
      )
    else { return }
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
  }

  @objc private func showSettings() {
    if settingsWindow == nil { settingsWindow = SettingsWindowController(store: store) }
    settingsWindow?.show()
  }
}

extension NSMenu {
  fileprivate func addItem(submenu: NSMenu, title: String) {
    let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
    item.submenu = submenu
    addItem(item)
  }
}
