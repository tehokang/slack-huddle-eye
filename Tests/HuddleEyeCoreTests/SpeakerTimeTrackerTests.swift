import XCTest

@testable import HuddleEyeCore

final class SpeakerTimeTrackerTests: XCTestCase {
  private let a = Participant(id: "UA", name: "가")
  private let b = Participant(id: "UB", name: "나")
  private let c = Participant(id: "UC", name: "다")

  private func active(_ speaking: Set<String>, participants: [Participant]? = nil) -> HuddleSnapshot {
    .active(
      participants: participants ?? [a, b, c],
      speakingIDs: speaking,
      windowFrame: CGRect(x: 10, y: 20, width: 300, height: 200)
    )
  }

  private func seconds(_ tracker: SpeakerTimeTracker, _ id: String) -> TimeInterval {
    tracker.rows.first { $0.id == id }?.seconds ?? -1
  }

  func test_한_사람이_말한_시간이_쌓인다() {
    var tracker = SpeakerTimeTracker()
    for step in 0...4 { tracker.ingest(active(["UA"]), at: Double(step) * 0.25) }
    XCTAssertEqual(seconds(tracker, "UA"), 1.0, accuracy: 0.001)
    XCTAssertEqual(seconds(tracker, "UB"), 0, accuracy: 0.001)
    XCTAssertEqual(tracker.status, .active)
  }

  func test_끼어들기_뒤에_이어_말하면_이어서_쌓인다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(active(["UB"]), at: 1.0)
    tracker.ingest(active(["UA"]), at: 1.5)
    XCTAssertEqual(seconds(tracker, "UA"), 1.0, accuracy: 0.001)
    XCTAssertEqual(seconds(tracker, "UB"), 0.5, accuracy: 0.001)
  }

  func test_동시에_말하면_둘_다_쌓인다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA", "UB"]), at: 0)
    tracker.ingest(active(["UA", "UB"]), at: 0.5)
    XCTAssertEqual(seconds(tracker, "UA"), 0.5, accuracy: 0.001)
    XCTAssertEqual(seconds(tracker, "UB"), 0.5, accuracy: 0.001)
  }

  func test_아무도_말하지_않으면_쌓이지_않는다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active([]), at: 0)
    tracker.ingest(active([]), at: 0.5)
    XCTAssertEqual(seconds(tracker, "UA"), 0, accuracy: 0.001)
  }

  func test_읽기_간격이_1초를_넘으면_그_구간은_버린다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 5)
    XCTAssertEqual(seconds(tracker, "UA"), 0, accuracy: 0.001)
    tracker.ingest(active(["UA"]), at: 5.5)
    XCTAssertEqual(seconds(tracker, "UA"), 0.5, accuracy: 0.001)
  }

  func test_순서는_처음_말한_순서이고_말하지_않은_사람은_뒤에_둔다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UC"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    XCTAssertEqual(tracker.rows.map(\.id), ["UC", "UA", "UB"])
  }

  func test_맨_윗줄은_지금_말하는_사람이고_조용해지면_마지막_발언자로_남는다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    XCTAssertEqual(tracker.headlineID, "UA")
    tracker.ingest(active(["UA", "UB"]), at: 0.25)
    XCTAssertEqual(tracker.headlineID, "UA")
    tracker.ingest(active(["UB"]), at: 0.5)
    XCTAssertEqual(tracker.headlineID, "UB")
    tracker.ingest(active([]), at: 0.75)
    XCTAssertEqual(tracker.headlineID, "UB")
    XCTAssertEqual(tracker.rows.first { $0.id == "UB" }?.isSpeaking, false)
  }

  func test_제한_시간_판정() {
    XCTAssertEqual(LimitState.evaluate(seconds: 89.9, limit: 120), .normal)
    XCTAssertEqual(LimitState.evaluate(seconds: 90, limit: 120), .warning)
    XCTAssertEqual(LimitState.evaluate(seconds: 120, limit: 120), .warning)
    XCTAssertEqual(LimitState.evaluate(seconds: 120.1, limit: 120), .over)
  }

  func test_초기화하면_시간이_0으로_돌아간다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.reset()
    XCTAssertTrue(tracker.rows.isEmpty)
    XCTAssertNil(tracker.headlineID)
    tracker.ingest(active(["UA"]), at: 0.75)
    XCTAssertEqual(seconds(tracker, "UA"), 0, accuracy: 0.001)
  }

  func test_허들이_2초_넘게_사라졌다가_다시_시작되면_0에서_시작한다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(.noHuddle, at: 1.0)
    XCTAssertEqual(tracker.status, .active)
    tracker.ingest(.noHuddle, at: 3.0)
    XCTAssertEqual(tracker.status, .idle)
    XCTAssertEqual(seconds(tracker, "UA"), 0.5, accuracy: 0.001)
    tracker.ingest(active([], participants: [b]), at: 10)
    XCTAssertEqual(tracker.rows.map(\.id), ["UB"])
    XCTAssertEqual(tracker.status, .active)
  }

  func test_허들이_잠깐_안_보였다가_돌아오면_기록을_유지한다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(.noHuddle, at: 0.75)
    tracker.ingest(active(["UA"]), at: 1.0)
    tracker.ingest(active(["UA"]), at: 1.25)
    XCTAssertEqual(tracker.status, .active)
    XCTAssertEqual(seconds(tracker, "UA"), 0.75, accuracy: 0.001)
  }

  func test_타일을_못_읽는_동안에는_쌓지_않고_2초가_지나면_상태를_바꾼다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(.unreadable, at: 0.25)
    XCTAssertEqual(tracker.status, .active)
    tracker.ingest(.unreadable, at: 2.5)
    XCTAssertEqual(tracker.status, .unreadable)
    tracker.ingest(active(["UA"]), at: 2.75)
    XCTAssertEqual(tracker.status, .active)
    XCTAssertEqual(seconds(tracker, "UA"), 0, accuracy: 0.001)
  }

  func test_권한이_없으면_바로_상태를_바꾼다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(.noPermission, at: 0)
    XCTAssertEqual(tracker.status, .noPermission)
    tracker.ingest(.noHuddle, at: 0.25)
    XCTAssertEqual(tracker.status, .idle)
  }

  func test_허들_창_위치를_전달한다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active([]), at: 0)
    XCTAssertEqual(tracker.windowFrame, CGRect(x: 10, y: 20, width: 300, height: 200))
  }
}
