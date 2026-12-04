import CoreGraphics

/// HUD 창이 놓인 자리에 대한 계산.
public enum HUDPlacement {
  /// 한 화면 안에 가로·세로로 이만큼은 보여야 사용자가 보고 잡아끌 수 있다.
  public static let minVisible: CGFloat = 40

  /// 창이 어느 화면에서든 잡아끌 만큼 보이는지. 화면 배치가 바뀌면 끌어다 둔 자리가 화면 밖이 될 수 있다.
  public static func isReachable(_ frame: CGRect, screens: [CGRect]) -> Bool {
    screens.contains { screen in
      let visible = screen.intersection(frame)
      return !visible.isNull && visible.width >= minVisible && visible.height >= minVisible
    }
  }
}
