import Foundation

/// HUD 목록에 누구를 보여 줄지.
public enum ListMode: String, CaseIterable, Equatable {
  case all
  /// 누적 시간이 0인 사람을 뺀다.
  case spokenOnly
  /// 맨 윗줄만 둔다.
  case currentOnly
}

/// 사용자 설정. 저장은 앱 쪽이 하고, 여기서는 값과 허용 범위만 정한다.
public struct Settings: Equatable {
  public static let limitRange: ClosedRange<TimeInterval> = 10...3600
  public static let meetingGoalRange: ClosedRange<TimeInterval> = 60...10800
  /// 0이면 끈다.
  public static let minSpeechRange: ClosedRange<TimeInterval> = 0...10

  public var limit: TimeInterval = 120
  /// nil이면 목표 없이 경과 시간만 보여 준다.
  public var meetingGoal: TimeInterval? = 900
  public var minSpeech: TimeInterval = 0.5
  public var listMode: ListMode = .all
  public var showShare = true
  public var alertFlash = true
  public var alertSound = false
  public var hideFromCapture = true

  public init() {}

  /// 범위를 벗어난 값을 기본값으로 돌린다.
  public func sanitized() -> Settings {
    let defaults = Settings()
    var result = self
    if !Self.limitRange.contains(limit) { result.limit = defaults.limit }
    if let goal = meetingGoal, !Self.meetingGoalRange.contains(goal) { result.meetingGoal = defaults.meetingGoal }
    if !Self.minSpeechRange.contains(minSpeech) { result.minSpeech = defaults.minSpeech }
    return result
  }
}
