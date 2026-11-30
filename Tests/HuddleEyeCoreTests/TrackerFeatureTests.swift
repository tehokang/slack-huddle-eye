import XCTest

@testable import HuddleEyeCore

final class TrackerFeatureTests: XCTestCase {
  private let a = Participant(id: "UA", name: "가")
  private let b = Participant(id: "UB", name: "나")
  private let c = Participant(id: "UC", name: "다")

  private func active(_ speaking: Set<String>) -> HuddleSnapshot {
    .active(participants: [a, b, c], speakingIDs: speaking, windowFrame: .zero)
  }

  private func seconds(_ tracker: SpeakerTimeTracker, _ id: String) -> TimeInterval {
    tracker.rows.first { $0.id == id }?.seconds ?? -1
  }

  // MARK: - 짧은 소리 무시

  func test_짧은_소리는_인정되기_전까지_시간도_순서도_반영하지_않는다() {
    var tracker = SpeakerTimeTracker(minSpeech: 0.5)
    tracker.ingest(active(["UB"]), at: 0)
    tracker.ingest(active(["UB"]), at: 0.25)
    XCTAssertEqual(seconds(tracker, "UB"), 0, accuracy: 0.001)
    XCTAssertNil(tracker.headlineID)
    XCTAssertEqual(tracker.rows.first { $0.id == "UB" }?.isSpeaking, false)
    XCTAssertEqual(tracker.rows.map(\.id), ["UA", "UB", "UC"])
  }

  func test_보류가_기준에_닿으면_보류분을_소급해_더하고_이후는_바로_더한다() {
    var tracker = SpeakerTimeTracker(minSpeech: 0.5)
    tracker.ingest(active(["UB"]), at: 0)
    tracker.ingest(active(["UB"]), at: 0.25)
    tracker.ingest(active(["UB"]), at: 0.5)
    XCTAssertEqual(seconds(tracker, "UB"), 0.5, accuracy: 0.001)
    XCTAssertEqual(tracker.headlineID, "UB")
    XCTAssertEqual(tracker.rows.first?.id, "UB")
    XCTAssertEqual(tracker.rows.first?.isSpeaking, true)
    tracker.ingest(active(["UB"]), at: 0.75)
    XCTAssertEqual(seconds(tracker, "UB"), 0.75, accuracy: 0.001)
  }

  func test_인정_전에_꺼지면_보류분을_버린다() {
    var tracker = SpeakerTimeTracker(minSpeech: 0.5)
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.25)
    tracker.ingest(active([]), at: 0.5)
    // 표시가 보인 읽기는 직전 간격을 보류에 더하므로 0.25초만 쌓였다가 버려진다.
    tracker.ingest(active(["UA"]), at: 0.75)
    tracker.ingest(active([]), at: 1.0)
    XCTAssertEqual(seconds(tracker, "UA"), 0, accuracy: 0.001)
    XCTAssertNil(tracker.headlineID)
  }

  func test_인정된_발언이_끝나면_다음_발언은_다시_보류부터_시작한다() {
    var tracker = SpeakerTimeTracker(minSpeech: 0.5)
    for step in 0...3 { tracker.ingest(active(["UA"]), at: Double(step) * 0.25) }
    XCTAssertEqual(seconds(tracker, "UA"), 0.75, accuracy: 0.001)
    tracker.ingest(active([]), at: 1.0)
    tracker.ingest(active(["UA"]), at: 1.25)
    XCTAssertEqual(seconds(tracker, "UA"), 0.75, accuracy: 0.001)
    XCTAssertEqual(tracker.rows.first { $0.id == "UA" }?.isSpeaking, false)
  }

  func test_minSpeech가_0이면_첫_읽기부터_말하는_중이다() {
    var tracker = SpeakerTimeTracker(minSpeech: 0)
    tracker.ingest(active(["UA"]), at: 0)
    XCTAssertEqual(tracker.headlineID, "UA")
    tracker.ingest(active(["UA"]), at: 0.25)
    XCTAssertEqual(seconds(tracker, "UA"), 0.25, accuracy: 0.001)
  }

  // MARK: - 회의 전체 시간

  func test_회의_시간은_허들이_active인_동안_쌓이고_1초_넘는_간격은_버린다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active([]), at: 0)
    tracker.ingest(active([]), at: 0.5)
    tracker.ingest(active(["UA"]), at: 1.0)
    XCTAssertEqual(tracker.meetingSeconds, 1.0, accuracy: 0.001)
    tracker.ingest(active([]), at: 5.0)
    XCTAssertEqual(tracker.meetingSeconds, 1.0, accuracy: 0.001)
    tracker.ingest(.unreadable, at: 5.25)
    tracker.ingest(active([]), at: 5.5)
    XCTAssertEqual(tracker.meetingSeconds, 1.0, accuracy: 0.001)
  }

  func test_회의_시간은_초기화와_새_허들에서_0이_된다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active([]), at: 0)
    tracker.ingest(active([]), at: 0.5)
    tracker.reset()
    XCTAssertEqual(tracker.meetingSeconds, 0)
    tracker.ingest(active([]), at: 1.0)
    tracker.ingest(active([]), at: 1.5)
    tracker.ingest(.noHuddle, at: 2.0)
    tracker.ingest(.noHuddle, at: 4.0)
    XCTAssertEqual(tracker.meetingSeconds, 0.5, accuracy: 0.001)
    tracker.ingest(active([]), at: 10)
    XCTAssertEqual(tracker.meetingSeconds, 0)
  }

  // MARK: - 발언 비율

  func test_발언_비율은_전체_발언_시간_합에_대한_몫이다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active(["UA"]), at: 0)
    tracker.ingest(active(["UA"]), at: 0.5)
    tracker.ingest(active(["UB"]), at: 1.0)
    XCTAssertEqual(tracker.totalSpeechSeconds, 1.0, accuracy: 0.001)
    XCTAssertEqual(tracker.rows.first { $0.id == "UA" }?.share ?? -1, 0.5, accuracy: 0.001)
    XCTAssertEqual(tracker.rows.first { $0.id == "UB" }?.share ?? -1, 0.5, accuracy: 0.001)
    XCTAssertEqual(tracker.rows.first { $0.id == "UC" }?.share ?? -1, 0, accuracy: 0.001)
  }

  func test_발언이_없으면_비율은_모두_0이다() {
    var tracker = SpeakerTimeTracker()
    tracker.ingest(active([]), at: 0)
    XCTAssertEqual(tracker.rows.map(\.share), [0, 0, 0])
  }

  // MARK: - 새 초과 통지

  func test_제한을_처음_넘는_순간_한_번만_알린다() {
    var tracker = SpeakerTimeTracker(limit: 0.5)
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0), [])
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0.25), [])
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0.5), [])
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0.75), ["UA"])
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 1.0), [])
    tracker.ingest(active([]), at: 1.25)
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 1.5), [])
  }

  func test_동시에_넘으면_둘_다_알린다() {
    var tracker = SpeakerTimeTracker(limit: 0.2)
    tracker.ingest(active(["UA", "UB"]), at: 0)
    XCTAssertEqual(tracker.ingest(active(["UA", "UB"]), at: 0.25), ["UA", "UB"])
  }

  func test_초기화와_새_허들_뒤에는_다시_알린다() {
    var tracker = SpeakerTimeTracker(limit: 0.2)
    tracker.ingest(active(["UA"]), at: 0)
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0.25), ["UA"])
    tracker.reset()
    tracker.ingest(active(["UA"]), at: 0.5)
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0.75), ["UA"])
    tracker.ingest(.noHuddle, at: 1.0)
    tracker.ingest(.noHuddle, at: 3.0)
    tracker.ingest(active(["UA"]), at: 10)
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 10.25), ["UA"])
  }

  func test_짧은_소리_보류분이_소급되어_넘어도_알린다() {
    var tracker = SpeakerTimeTracker(limit: 0.4, minSpeech: 0.5)
    tracker.ingest(active(["UA"]), at: 0)
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0.25), [])
    XCTAssertEqual(tracker.ingest(active(["UA"]), at: 0.5), ["UA"])
  }
}
