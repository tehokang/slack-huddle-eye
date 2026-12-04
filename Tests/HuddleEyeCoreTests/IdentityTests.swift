import XCTest

@testable import HuddleEyeCore

/// 슬랙은 보기에 따라 타일에 사용자 ID를 주지 않는다. 그때는 이름이 ID를 대신하는데, 같은 사람이 두 줄이 되면 안 된다.
final class IdentityTests: XCTestCase {
  private func snapshot(_ people: [Participant], speaking: Set<String> = []) -> HuddleSnapshot {
    .active(participants: people, speakingIDs: speaking, windowFrame: .zero)
  }

  private let withID = [Participant(id: "U01ABCDE2FG", name: "홍길동(개발)"), Participant(id: "U01ABCDE2FH", name: "김철수")]
  private let nameOnly = [Participant(id: "홍길동(개발)", name: "홍길동(개발)"), Participant(id: "김철수", name: "김철수")]

  func test_ID가_있던_사람이_이름만으로_와도_같은_줄에_이어서_센다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(snapshot(withID, speaking: ["U01ABCDE2FG"]), at: 0)
    tracker.ingest(snapshot(withID, speaking: ["U01ABCDE2FG"]), at: 1)
    tracker.ingest(snapshot(nameOnly, speaking: ["홍길동(개발)"]), at: 1.25)
    tracker.ingest(snapshot(nameOnly, speaking: ["홍길동(개발)"]), at: 2.25)

    XCTAssertEqual(tracker.rows.count, 2)
    XCTAssertEqual(tracker.rows.first?.name, "홍길동(개발)")
    XCTAssertEqual(tracker.rows.first?.seconds ?? 0, 2.25, accuracy: 0.001)
    XCTAssertEqual(tracker.rows.first?.isSpeaking, true)
  }

  func test_이름만으로_먼저_온_사람이_ID로_와도_같은_줄이다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(snapshot(nameOnly, speaking: ["김철수"]), at: 0)
    tracker.ingest(snapshot(nameOnly, speaking: ["김철수"]), at: 1)
    tracker.ingest(snapshot(withID, speaking: ["U01ABCDE2FH"]), at: 1.5)

    XCTAssertEqual(tracker.rows.count, 2)
    XCTAssertEqual(tracker.rows.first { $0.name == "김철수" }?.seconds ?? 0, 1.5, accuracy: 0.001)
  }

  func test_ID가_다른_동명이인은_따로_센다() {
    var tracker = SpeakerTimeTracker()
    let twins = [Participant(id: "U01ABCDE2FG", name: "김철수"), Participant(id: "U01ABCDE2FH", name: "김철수")]
    tracker.ingest(snapshot(twins), at: 0)
    XCTAssertEqual(tracker.rows.count, 2)
  }
}
