import XCTest

@testable import HuddleEyeCore

final class HUDPlacementTests: XCTestCase {
  private let screens = [CGRect(x: 0, y: 0, width: 3840, height: 2160), CGRect(x: -3840, y: 0, width: 3840, height: 2160)]

  func test_화면_안에_있으면_닿을_수_있다() {
    XCTAssertTrue(HUDPlacement.isReachable(CGRect(x: 100, y: 1700, width: 260, height: 387), screens: screens))
    XCTAssertTrue(HUDPlacement.isReachable(CGRect(x: -2000, y: 100, width: 260, height: 387), screens: screens))
  }

  func test_모든_화면_밖이면_닿을_수_없다() {
    // 실제로 겪은 값. 화면 배치가 바뀐 뒤 HUD가 어느 화면에도 없는 자리에 남았다.
    XCTAssertFalse(HUDPlacement.isReachable(CGRect(x: -417, y: -2856, width: 260, height: 387), screens: screens))
  }

  func test_모서리만_걸치면_닿을_수_없다() {
    XCTAssertFalse(HUDPlacement.isReachable(CGRect(x: 3830, y: 100, width: 260, height: 387), screens: screens))
    XCTAssertFalse(HUDPlacement.isReachable(CGRect(x: 100, y: 2150, width: 260, height: 387), screens: screens))
  }

  func test_잡아끌_만큼_보이면_닿을_수_있다() {
    XCTAssertTrue(HUDPlacement.isReachable(CGRect(x: 3700, y: 100, width: 260, height: 387), screens: screens))
  }

  func test_화면이_없으면_닿을_수_없다() {
    XCTAssertFalse(HUDPlacement.isReachable(CGRect(x: 0, y: 0, width: 260, height: 100), screens: []))
  }
}
