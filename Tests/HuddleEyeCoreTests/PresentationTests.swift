import XCTest

@testable import HuddleEyeCore

final class RowLayoutTests: XCTestCase {
  private func row(_ id: String, _ seconds: TimeInterval, speaking: Bool = false) -> SpeakerTime {
    SpeakerTime(id: id, name: id, seconds: seconds, isSpeaking: speaking, share: 0)
  }

  private lazy var rows = [row("UA", 30), row("UB", 10, speaking: true), row("UC", 0)]

  func test_전체는_맨_윗줄과_나머지_모두다() {
    let layout = RowLayout(rows: rows, headlineID: "UB", mode: .all)
    XCTAssertEqual(layout.headline?.id, "UB")
    XCTAssertEqual(layout.others.map(\.id), ["UA", "UC"])
  }

  func test_말한_사람만은_누적_0인_사람을_뺀다() {
    let layout = RowLayout(rows: rows, headlineID: "UB", mode: .spokenOnly)
    XCTAssertEqual(layout.headline?.id, "UB")
    XCTAssertEqual(layout.others.map(\.id), ["UA"])
  }

  func test_지금_말하는_사람만은_맨_윗줄만_둔다() {
    let layout = RowLayout(rows: rows, headlineID: "UB", mode: .currentOnly)
    XCTAssertEqual(layout.headline?.id, "UB")
    XCTAssertTrue(layout.others.isEmpty)
  }

  func test_맨_윗줄이_없으면_비운다() {
    let layout = RowLayout(rows: rows, headlineID: nil, mode: .all)
    XCTAssertNil(layout.headline)
    XCTAssertEqual(layout.others.map(\.id), ["UA", "UB", "UC"])
  }
}

final class SummaryTests: XCTestCase {
  private let labels = SummaryLabels(title: "허들 요약", total: "총", over: "초과")

  func test_시간_글자() {
    XCTAssertEqual(TimeText.short(0), "0:00")
    XCTAssertEqual(TimeText.short(130.9), "2:10")
    XCTAssertEqual(TimeText.short(3725), "62:05")
    XCTAssertEqual(TimeText.padded(462), "07:42")
    XCTAssertEqual(TimeText.padded(900), "15:00")
  }

  func test_요약_글_형식() {
    let rows = [
      SpeakerTime(id: "UA", name: "홍길동", seconds: 130, isSpeaking: false, share: 0.31),
      SpeakerTime(id: "UB", name: "김철수", seconds: 105, isSpeaking: true, share: 0.25),
    ]
    let text = Summary.text(rows: rows, meetingSeconds: 754, limit: 120, labels: labels)
    XCTAssertEqual(text, "허들 요약 · 총 12:34\n홍길동  2:10 (31%) 초과\n김철수  1:45 (25%)")
  }

  func test_영어_문구도_인자로_받는다() {
    let rows = [SpeakerTime(id: "UA", name: "Jane", seconds: 121, isSpeaking: false, share: 1)]
    let english = SummaryLabels(title: "Huddle summary", total: "total", over: "over")
    XCTAssertEqual(
      Summary.text(rows: rows, meetingSeconds: 60, limit: 120, labels: english),
      "Huddle summary · total 1:00\nJane  2:01 (100%) over"
    )
  }

  func test_기록이_없으면_nil() {
    XCTAssertNil(Summary.text(rows: [], meetingSeconds: 0, limit: 120, labels: labels))
  }
}
