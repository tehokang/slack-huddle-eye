import Foundation

/// HUD가 그릴 줄 배치. 맨 윗줄과 그 아래 목록.
public struct RowLayout: Equatable {
  public let headline: SpeakerTime?
  public let others: [SpeakerTime]

  public init(rows: [SpeakerTime], headlineID: String?, mode: ListMode) {
    headline = rows.first { $0.id == headlineID }
    let rest = rows.filter { $0.id != headlineID }
    switch mode {
    case .all: others = rest
    case .spokenOnly: others = rest.filter { $0.seconds > 0 }
    case .currentOnly: others = []
    }
  }
}

public enum TimeText {
  /// 130 → "2:10"
  public static func short(_ seconds: TimeInterval) -> String {
    let total = Int(max(0, seconds))
    return String(format: "%d:%02d", total / 60, total % 60)
  }

  /// 462 → "07:42"
  public static func padded(_ seconds: TimeInterval) -> String {
    let total = Int(max(0, seconds))
    return String(format: "%02d:%02d", total / 60, total % 60)
  }
}

/// 요약 글에 들어갈 문구. 언어별 문구는 앱 쪽이 넘긴다.
public struct SummaryLabels: Equatable {
  public let title: String
  public let total: String
  public let over: String

  public init(title: String, total: String, over: String) {
    self.title = title
    self.total = total
    self.over = over
  }
}

public enum Summary {
  /// 클립보드에 넣을 요약 글. 기록이 없으면 nil.
  public static func text(
    rows: [SpeakerTime], meetingSeconds: TimeInterval, limit: TimeInterval, labels: SummaryLabels
  ) -> String? {
    guard !rows.isEmpty else { return nil }
    var lines = ["\(labels.title) · \(labels.total) \(TimeText.short(meetingSeconds))"]
    for row in rows {
      let percent = Int((row.share * 100).rounded())
      var line = "\(row.name)  \(TimeText.short(row.seconds)) (\(percent)%)"
      if LimitState.evaluate(seconds: row.seconds, limit: limit) == .over { line += " \(labels.over)" }
      lines.append(line)
    }
    return lines.joined(separator: "\n")
  }
}
