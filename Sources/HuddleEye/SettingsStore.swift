import Foundation
import HuddleEyeCore

/// 설정을 UserDefaults에 저장한다. 메인 스레드에서만 쓴다.
final class SettingsStore: ObservableObject {
  private enum Key {
    static let limit = "limitSeconds"
    /// 0이면 목표 없음.
    static let meetingGoal = "meetingGoalSeconds"
    static let minSpeech = "minSpeechSeconds"
    static let rejoinMode = "rejoinMode"
    static let listMode = "listMode"
    static let showShare = "showShare"
    static let textScale = "textScale"
    static let alertFlash = "alertFlash"
    static let alertSound = "alertSound"
    static let hideFromCapture = "hideFromCapture"
    static let didShowSettings = "didShowSettings"
  }

  @Published var settings: Settings {
    didSet { save() }
  }

  private let defaults: UserDefaults

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    var loaded = Settings()
    if let value = defaults.object(forKey: Key.limit) as? Double { loaded.limit = value }
    if let value = defaults.object(forKey: Key.meetingGoal) as? Double { loaded.meetingGoal = value > 0 ? value : nil }
    if let value = defaults.object(forKey: Key.minSpeech) as? Double { loaded.minSpeech = value }
    if let raw = defaults.string(forKey: Key.rejoinMode), let mode = RejoinMode(rawValue: raw) { loaded.rejoinMode = mode }
    if let raw = defaults.string(forKey: Key.listMode), let mode = ListMode(rawValue: raw) { loaded.listMode = mode }
    if let value = defaults.object(forKey: Key.showShare) as? Bool { loaded.showShare = value }
    if let value = defaults.object(forKey: Key.textScale) as? Double { loaded.textScale = value }
    if let value = defaults.object(forKey: Key.alertFlash) as? Bool { loaded.alertFlash = value }
    if let value = defaults.object(forKey: Key.alertSound) as? Bool { loaded.alertSound = value }
    if let value = defaults.object(forKey: Key.hideFromCapture) as? Bool { loaded.hideFromCapture = value }
    settings = loaded.sanitized()
  }

  /// 처음 실행이면 true를 돌려주고, 다음부터는 false다.
  func consumeFirstLaunch() -> Bool {
    guard !defaults.bool(forKey: Key.didShowSettings) else { return false }
    defaults.set(true, forKey: Key.didShowSettings)
    return true
  }

  private func save() {
    defaults.set(settings.limit, forKey: Key.limit)
    defaults.set(settings.meetingGoal ?? 0, forKey: Key.meetingGoal)
    defaults.set(settings.minSpeech, forKey: Key.minSpeech)
    defaults.set(settings.rejoinMode.rawValue, forKey: Key.rejoinMode)
    defaults.set(settings.listMode.rawValue, forKey: Key.listMode)
    defaults.set(settings.showShare, forKey: Key.showShare)
    defaults.set(settings.textScale, forKey: Key.textScale)
    defaults.set(settings.alertFlash, forKey: Key.alertFlash)
    defaults.set(settings.alertSound, forKey: Key.alertSound)
    defaults.set(settings.hideFromCapture, forKey: Key.hideFromCapture)
  }
}
