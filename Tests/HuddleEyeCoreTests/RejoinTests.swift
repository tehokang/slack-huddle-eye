import XCTest

@testable import HuddleEyeCore

/// 허들에서 나갔다가 다시 들어왔을 때의 기록 처리.
final class RejoinTests: XCTestCase {
  private let a = Participant(id: "UA", name: "가")
  private let b = Participant(id: "UB", name: "나")

  private func active(_ speaking: Set<String>) -> HuddleSnapshot {
    .active(participants: [a, b], speakingIDs: speaking, windowFrame: .zero)
  }

  private func seconds(_ tracker: SpeakerTimeTracker, _ id: String) -> TimeInterval {
    tracker.rows.first { $0.id == id }?.seconds ?? -1
  }

  /// 0~1초 동안 UA가 말하고, 1초에 허들이 사라져 끝난 것으로 확정된 상태.
  private func endedTracker(_ mode: RejoinMode) -> SpeakerTimeTracker {
    var tracker = SpeakerTimeTracker(rejoinMode: mode)
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 1)
    tracker.ingest(.noHuddle, at: 1.25)
    tracker.ingest(.noHuddle, at: 3.5)
    XCTAssertEqual(tracker.status, .idle)
    return tracker
  }

  func test_기본은_항상_처음부터다() {
    XCTAssertEqual(SpeakerTimeTracker().rejoinMode, .alwaysReset)
    var tracker = endedTracker(.alwaysReset)
    tracker.ingest(active([]), at: 10)
    XCTAssertEqual(seconds(tracker, "UA"), 0)
    XCTAssertEqual(tracker.meetingSeconds, 0)
  }

  func test_기준_시간_안에_돌아오면_이어서_세고_나가_있던_시간도_회의에_넣는다() {
    var tracker = endedTracker(.resumeIfSoon)
    tracker.ingest(active(["UB"]), at: 301)
    XCTAssertEqual(seconds(tracker, "UA"), 1, accuracy: 0.001)
    XCTAssertEqual(tracker.headlineID, "UB")
    // 마지막으로 읽은 1초부터 301초까지 300초를 회의 시간에 더한다.
    XCTAssertEqual(tracker.meetingSeconds, 301, accuracy: 0.001)
    tracker.ingest(active(["UB"]), at: 301.5)
    XCTAssertEqual(seconds(tracker, "UB"), 0.5, accuracy: 0.001)
    XCTAssertEqual(tracker.meetingSeconds, 301.5, accuracy: 0.001)
  }

  func test_기준_시간을_넘겨_돌아오면_처음부터다() {
    var tracker = endedTracker(.resumeIfSoon)
    tracker.ingest(active([]), at: 301.5)
    XCTAssertEqual(seconds(tracker, "UA"), 0)
    XCTAssertEqual(tracker.meetingSeconds, 0)
  }

  func test_항상_이어서는_오래_지나도_기록을_두고_나가_있던_시간은_넣지_않는다() {
    var tracker = endedTracker(.alwaysResume)
    tracker.ingest(active([]), at: 90000)
    XCTAssertEqual(seconds(tracker, "UA"), 1, accuracy: 0.001)
    XCTAssertEqual(tracker.meetingSeconds, 1, accuracy: 0.001)
  }

  func test_이어서_세다가_직접_초기화하면_지워진다() {
    var tracker = endedTracker(.alwaysResume)
    tracker.reset()
    tracker.ingest(active([]), at: 10)
    XCTAssertEqual(seconds(tracker, "UA"), 0)
    XCTAssertEqual(tracker.meetingSeconds, 0)
  }

  func test_나가_있는_동안_방식을_바꾸면_돌아올_때의_방식을_따른다() {
    var tracker = endedTracker(.resumeIfSoon)
    tracker.rejoinMode = .alwaysReset
    tracker.ingest(active([]), at: 10)
    XCTAssertEqual(seconds(tracker, "UA"), 0)
  }

  func test_설정_기본값은_잠깐_나갔다_오면_이어서다() {
    XCTAssertEqual(Settings().rejoinMode, .resumeIfSoon)
    XCTAssertEqual(SpeakerTimeTracker.rejoinWindow, 300)
  }
}
