import Foundation
import HuddleEyeCore

/// HUD가 그릴 상태. 메인 스레드에서만 바꾼다.
final class HUDModel: ObservableObject {
  static let flashDuration: TimeInterval = 1.5

  @Published var status: TrackerStatus = .idle
  @Published var headline: SpeakerTime?
  @Published var others: [SpeakerTime] = []
  @Published var limit: TimeInterval = 120
  @Published var meetingSeconds: TimeInterval = 0
  @Published var meetingGoal: TimeInterval?
  @Published var showShare = true
  @Published var textScale: Double = 1
  /// 허들이 없을 때 HUD를 불러내면 잠깐 안내를 보여 준다.
  @Published var idleNotice = false
  /// 지금 깜빡이는 줄의 사람 ID.
  @Published private(set) var flashing: Set<String> = []

  func apply(_ tracker: SpeakerTimeTracker, settings: Settings) {
    let layout = RowLayout(rows: tracker.rows, headlineID: tracker.headlineID, mode: settings.listMode)
    status = tracker.status
    limit = tracker.limit
    headline = layout.headline
    others = layout.others
    meetingSeconds = tracker.meetingSeconds
    meetingGoal = settings.meetingGoal
    showShare = settings.showShare
    textScale = settings.textScale
  }

  func flash(_ ids: Set<String>) {
    flashing.formUnion(ids)
    DispatchQueue.main.asyncAfter(deadline: .now() + Self.flashDuration) { [weak self] in
      self?.flashing.subtract(ids)
    }
  }

  func clearFlashing() {
    flashing = []
  }
}
