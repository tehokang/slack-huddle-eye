import XCTest

@testable import HuddleEyeCore

/// 공유 화면을 크게 보는 동안에는 슬랙이 참가자 타일을 그리지 않는다.
final class SpeakersHiddenTests: XCTestCase {
  private let a = Participant(id: "UA", name: "가")
  private let b = Participant(id: "UB", name: "나")
  private let hidden = HuddleSnapshot.speakersHidden(windowFrame: CGRect(x: 1, y: 2, width: 3, height: 4))

  private func active(_ speaking: Set<String>) -> HuddleSnapshot {
    .active(participants: [a, b], speakingIDs: speaking, windowFrame: .zero)
  }

  private func seconds(_ tracker: SpeakerTimeTracker, _ id: String) -> TimeInterval {
    tracker.rows.first { $0.id == id }?.seconds ?? -1
  }

  func test_타일이_숨겨지면_바로_상태가_바뀌고_기록은_남는다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(hidden, at: 0.75)
    XCTAssertEqual(tracker.status, .speakersHidden)
    XCTAssertEqual(tracker.windowFrame, CGRect(x: 1, y: 2, width: 3, height: 4))
    XCTAssertEqual(tracker.rows.map(\.id), ["UA", "UB"])
    XCTAssertEqual(tracker.headlineID, "UA")
  }

  func test_숨겨진_동안_발언_시간은_멈추고_회의_시간은_흐른다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(hidden, at: 1.0)
    tracker.ingest(hidden, at: 1.5)
    XCTAssertEqual(seconds(tracker, "UA"), 0.5, accuracy: 0.001)
    XCTAssertEqual(tracker.rows.first?.isSpeaking, false)
    XCTAssertEqual(tracker.meetingSeconds, 1.5, accuracy: 0.001)
  }

  func test_타일이_다시_보이면_숨겨진_구간은_발언으로_세지_않는다() {
    var tracker = SpeakerTimeTracker(minSpeech: 0.5)
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(hidden, at: 1.0)
    tracker.ingest(active(["UA"]), at: 1.5)
    XCTAssertEqual(tracker.status, .active)
    // 다시 보인 뒤에는 보류부터 새로 시작한다.
    XCTAssertEqual(seconds(tracker, "UA"), 1.0, accuracy: 0.001)
    XCTAssertEqual(tracker.meetingSeconds, 1.5, accuracy: 0.001)
  }

  func test_허들이_끝난_뒤_숨겨진_상태로_시작하면_새_허들로_본다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(.noHuddle, at: 1.0)
    tracker.ingest(.noHuddle, at: 3.5)
    tracker.ingest(hidden, at: 10)
    XCTAssertEqual(tracker.status, .speakersHidden)
    XCTAssertTrue(tracker.rows.isEmpty)
    XCTAssertEqual(tracker.meetingSeconds, 0)
  }

  func test_숨겨진_상태에서_잠깐_못_읽어도_바로_오류로_바꾸지_않는다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active([]), at: 0)
    tracker.ingest(hidden, at: 0.25)
    tracker.ingest(.unreadable, at: 0.5)
    XCTAssertEqual(tracker.status, .speakersHidden)
    tracker.ingest(.unreadable, at: 2.75)
    XCTAssertEqual(tracker.status, .unreadable)
  }
}
