import AppKit
import HuddleEyeCore
import SwiftUI

/// 테두리 없는 창도 버튼 클릭을 받게 한다.
private final class HUDPanel: NSPanel {
  var onDoubleClick: (() -> Void)?
  var contextMenu: NSMenu?

  override var canBecomeKey: Bool { true }

  /// 창 바탕 끌기가 클릭을 먼저 가져가므로, 더블클릭은 이벤트 단계에서 잡는다.
  override func sendEvent(_ event: NSEvent) {
    if event.type == .leftMouseDown, event.clickCount == 2 {
      onDoubleClick?()
      return
    }
    let isContextClick =
      event.type == .rightMouseDown || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
    if isContextClick, let menu = contextMenu, let view = contentView {
      NSMenu.popUpContextMenu(menu, with: event, for: view)
      return
    }
    super.sendEvent(event)
  }
}

/// 항상 위에 뜨는 HUD 창. 허들 창 위쪽 가운데에 붙어 따라다니고, 사용자가 끌어 옮기면 그 자리에 둔다.
final class HUDPanelController {
  private let panel: HUDPanel
  private let hosting: NSHostingView<HUDView>
  private var userMoved = false
  /// 코드가 마지막으로 놓은 위치. 창이 여기와 다른 곳으로 움직였으면 사용자가 끈 것이다.
  private var placedOrigin: CGPoint?
  private var moveObserver: NSObjectProtocol?

  /// HUD를 오른쪽 클릭(또는 control 클릭)했을 때 띄울 메뉴.
  var contextMenu: NSMenu? {
    get { panel.contextMenu }
    set { panel.contextMenu = newValue }
  }

  /// onDoubleClick은 HUD를 더블클릭했을 때 부른다.
  init(model: HUDModel, onDoubleClick: @escaping () -> Void) {
    hosting = NSHostingView(rootView: HUDView(model: model))
    panel = HUDPanel(
      contentRect: NSRect(x: 0, y: 0, width: 260, height: 60),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    panel.isFloatingPanel = true
    panel.level = .statusBar
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.hidesOnDeactivate = false
    panel.isMovableByWindowBackground = true
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.contentView = hosting
    panel.onDoubleClick = onDoubleClick

    moveObserver = NotificationCenter.default.addObserver(
      forName: NSWindow.didMoveNotification, object: panel, queue: .main
    ) { [weak self] _ in
      guard let self, let placed = self.placedOrigin else { return }
      let origin = self.panel.frame.origin
      if abs(origin.x - placed.x) > 1 || abs(origin.y - placed.y) > 1 { self.userMoved = true }
    }
  }

  /// 화면 공유·화면 캡처에 이 창을 넣지 않게 한다. 일부 캡처 경로에서는 무시될 수 있다.
  func setHiddenFromCapture(_ hidden: Bool) {
    panel.sharingType = hidden ? .none : .readOnly
  }

  /// 사용자가 끌어다 둔 자리를 잊는다. 다음 update에서 기본 자리로 돌아간다.
  func resetPosition() {
    userMoved = false
  }

  /// huddleFrame은 접근성 좌표(주 화면 왼쪽 위가 원점)다.
  func update(visible: Bool, huddleFrame: CGRect?) {
    guard visible else {
      panel.orderOut(nil)
      return
    }
    let size = hosting.fittingSize
    var origin = CGPoint.zero
    if userMoved {
      // 줄 수가 바뀌어 높이가 달라져도 윗변이 제자리에 있게 한다.
      origin = CGPoint(x: panel.frame.minX, y: panel.frame.maxY - size.height)
      // 화면 배치가 바뀌어 끌어다 둔 자리가 화면 밖이 되면 기본 자리로 돌아간다.
      let screens = NSScreen.screens.map(\.frame)
      if !HUDPlacement.isReachable(NSRect(origin: origin, size: size), screens: screens) { userMoved = false }
    }
    if !userMoved {
      origin = defaultOrigin(size: size, huddleFrame: huddleFrame)
    }
    placedOrigin = origin
    panel.setFrame(NSRect(origin: origin, size: size), display: true)
    if !panel.isVisible { panel.orderFrontRegardless() }
  }

  private func defaultOrigin(size: CGSize, huddleFrame: CGRect?) -> CGPoint {
    if let frame = huddleFrame, frame.width > 0, frame.height > 0, let primary = NSScreen.screens.first {
      // 접근성 좌표의 창 윗변(y)을 AppKit 좌표(왼쪽 아래 원점)로 바꾼다.
      let top = primary.frame.height - frame.minY
      return CGPoint(x: frame.midX - size.width / 2, y: top - size.height - 8)
    }
    let screen = NSScreen.main?.visibleFrame ?? .zero
    return CGPoint(x: screen.midX - size.width / 2, y: screen.maxY - size.height - 8)
  }
}
