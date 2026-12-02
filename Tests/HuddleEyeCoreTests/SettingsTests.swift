import XCTest

@testable import HuddleEyeCore

final class SettingsTests: XCTestCase {
  func test_기본값() {
    let s = Settings()
    XCTAssertEqual(s.limit, 120)
    XCTAssertEqual(s.meetingGoal, 900)
    XCTAssertEqual(s.minSpeech, 0.5)
    XCTAssertEqual(s.listMode, .all)
    XCTAssertTrue(s.showShare)
    XCTAssertTrue(s.alertFlash)
    XCTAssertFalse(s.alertSound)
    XCTAssertTrue(s.hideFromCapture)
  }

  func test_범위_안의_값은_그대로_둔다() {
    var s = Settings()
    s.limit = 10
    s.meetingGoal = 10800
    s.minSpeech = 0
    XCTAssertEqual(s.sanitized(), s)
    s.limit = 3600
    s.meetingGoal = 60
    s.minSpeech = 10
    XCTAssertEqual(s.sanitized(), s)
    s.minSpeech = 0.4
    XCTAssertEqual(s.sanitized(), s)
    s.meetingGoal = nil
    XCTAssertEqual(s.sanitized().meetingGoal, nil)
  }

  func test_범위를_벗어난_값은_기본값으로_돌린다() {
    var s = Settings()
    s.limit = 9
    s.meetingGoal = 59
    s.minSpeech = 10.1
    let fixed = s.sanitized()
    XCTAssertEqual(fixed.limit, 120)
    XCTAssertEqual(fixed.meetingGoal, 900)
    XCTAssertEqual(fixed.minSpeech, 0.5)

    s.limit = 3601
    s.meetingGoal = 10801
    s.minSpeech = -1
    XCTAssertEqual(s.sanitized(), Settings())

    s.limit = .nan
    s.meetingGoal = .infinity
    s.minSpeech = .nan
    XCTAssertEqual(s.sanitized().minSpeech, 0.5)
    XCTAssertEqual(s.sanitized().limit, 120)
    XCTAssertEqual(s.sanitized().meetingGoal, 900)
  }

  func test_목록_표시_원시값으로_되살린다() {
    for mode in ListMode.allCases { XCTAssertEqual(ListMode(rawValue: mode.rawValue), mode) }
    XCTAssertNil(ListMode(rawValue: "unknown"))
  }

  func testTextScaleDefaultsToOneAndKeepsValuesInRange() {
    var s = Settings()
    XCTAssertEqual(s.textScale, 1)
    s.textScale = 1.8
    XCTAssertEqual(s.sanitized().textScale, 1.8)
    s.textScale = 2.5
    XCTAssertEqual(s.sanitized().textScale, 2.5)
  }

  func testTextScaleOutOfRangeFallsBackToDefault() {
    var s = Settings()
    for bad in [0.5, 2.6, -1, Double.nan] {
      s.textScale = bad
      XCTAssertEqual(s.sanitized().textScale, 1)
    }
  }
}
