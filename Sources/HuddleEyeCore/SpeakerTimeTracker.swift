import CoreGraphics
import Foundation

/// HUD 한 줄에 그릴 값.
public struct SpeakerTime: Equatable {
  public let id: String
  public let name: String
  public let seconds: TimeInterval
  public let isSpeaking: Bool
  /// 전체 발언 시간 합에 대한 이 사람의 몫(0~1).
  public let share: Double

  public init(id: String, name: String, seconds: TimeInterval, isSpeaking: Bool, share: Double) {
    self.id = id
    self.name = name
    self.seconds = seconds
    self.isSpeaking = isSpeaking
    self.share = share
  }
}

public enum LimitState: Equatable {
  case normal
  case warning
  case over

  /// 제한의 75%부터 경고, 제한을 넘으면 초과.
  public static func evaluate(seconds: TimeInterval, limit: TimeInterval) -> LimitState {
    if seconds > limit { return .over }
    if seconds >= limit * SpeakerTimeTracker.warningRatio { return .warning }
    return .normal
  }
}

public enum TrackerStatus: Equatable {
  /// 허들이 없다. HUD를 숨긴다.
  case idle
  case noPermission
  case unreadable
  /// 허들은 이어지지만 지금 보기에서는 발언자가 보이지 않는다. 기록은 그대로 두고 발언 시간만 멈춘다.
  case speakersHidden
  case active
}

/// 스냅샷을 받아 사람별 누적 발언 시간을 쌓는다. 시스템 호출이 없는 순수 계산이다.
public struct SpeakerTimeTracker {
  /// 읽기 간격이 이 값을 넘으면(잠자기 등) 그 구간은 더하지 않는다.
  public static let maxGap: TimeInterval = 1.0
  /// 허들이 안 보이거나 타일을 못 읽는 상태가 이만큼 이어져야 상태를 바꾼다.
  public static let settleDelay: TimeInterval = 2.0
  public static let warningRatio = 0.75
  /// `resumeIfSoon`에서 이 시간 안에 돌아오면 이어서 센다.
  public static let rejoinWindow: TimeInterval = 300

  public var limit: TimeInterval
  /// 발언 표시가 이만큼 이어져야 발언으로 인정한다. 0이면 바로 인정한다.
  public var minSpeech: TimeInterval
  public var rejoinMode: RejoinMode
  public private(set) var status: TrackerStatus = .idle
  /// 맨 윗줄에 둘 사람. 지금 말하는 사람이고, 아무도 말하지 않으면 마지막 발언자다.
  public private(set) var headlineID: String?
  public private(set) var windowFrame: CGRect?
  /// 허들을 읽고 있는 동안의 경과 시간. 발언자가 숨겨진 보기에서도 흐른다.
  public private(set) var meetingSeconds: TimeInterval = 0

  private var seconds: [String: TimeInterval] = [:]
  private var names: [String: String] = [:]
  private var roster: [String] = []
  /// 이름으로 처음 본 사람의 ID. 슬랙이 보기에 따라 사용자 ID를 주지 않아 이름이 ID를 대신할 때 같은 사람으로 잇는다.
  private var idByName: [String: String] = [:]
  private var spokenOrder: [String] = []
  /// 발언으로 인정된 사람. 인정 전에는 pending에 보류 시간을 쌓는다.
  private var speaking: Set<String> = []
  private var pending: [String: TimeInterval] = [:]
  private var alerted: Set<String> = []
  private var lastTick: TimeInterval?
  /// 허들 창을 마지막으로 읽은 시각. 다시 들어왔을 때 얼마나 나가 있었는지 잰다.
  private var lastSeenAt: TimeInterval?
  private var noHuddleSince: TimeInterval?
  private var unreadableSince: TimeInterval?
  private var huddleEnded = false

  public init(limit: TimeInterval = 120, minSpeech: TimeInterval = 0, rejoinMode: RejoinMode = .alwaysReset) {
    self.limit = limit
    self.minSpeech = minSpeech
    self.rejoinMode = rejoinMode
  }

  public var totalSpeechSeconds: TimeInterval {
    seconds.values.reduce(0, +)
  }

  /// 허들 창을 읽고 있는 상태. 여기서 벗어날 때는 잠깐의 읽기 실패에 흔들리지 않게 기다린다.
  private var isReadingHuddle: Bool {
    status == .active || status == .speakersHidden
  }

  /// 처음 말한 순서대로, 아직 말하지 않은 사람은 뒤에 둔다.
  public var rows: [SpeakerTime] {
    let total = totalSpeechSeconds
    let ordered = spokenOrder + roster.filter { !spokenOrder.contains($0) }
    return ordered.map {
      let spoken = seconds[$0] ?? 0
      return SpeakerTime(
        id: $0, name: names[$0] ?? $0, seconds: spoken, isSpeaking: speaking.contains($0),
        share: total > 0 ? spoken / total : 0
      )
    }
  }

  /// 이번 읽기에서 제한을 처음 넘은 사람의 ID를 돌려준다.
  @discardableResult
  public mutating func ingest(_ snapshot: HuddleSnapshot, at now: TimeInterval) -> Set<String> {
    switch snapshot {
    case let .active(participants, speakingIDs, frame):
      return ingestActive(participants: participants, speakingIDs: speakingIDs, frame: frame, now: now)
    case let .speakersHidden(frame):
      beginReading(frame: frame, at: now)
      meetingSeconds += tick(at: now)
      speaking = []
      pending = [:]
      status = .speakersHidden
    case .noHuddle:
      stopClock()
      unreadableSince = nil
      let since = noHuddleSince ?? now
      noHuddleSince = since
      if !isReadingHuddle || now - since >= Self.settleDelay {
        status = .idle
        windowFrame = nil
        huddleEnded = true
      }
    case .unreadable:
      stopClock()
      noHuddleSince = nil
      let since = unreadableSince ?? now
      unreadableSince = since
      if !isReadingHuddle || now - since >= Self.settleDelay {
        status = .unreadable
      }
    case .noPermission:
      stopClock()
      noHuddleSince = nil
      unreadableSince = nil
      status = .noPermission
    }
    return []
  }

  /// 모든 기록을 지운다. 허들 중이면 다음 읽기에서 참가자 목록이 다시 채워진다.
  public mutating func reset() {
    seconds = [:]
    names = [:]
    roster = []
    idByName = [:]
    spokenOrder = []
    speaking = []
    pending = [:]
    alerted = []
    headlineID = nil
    lastTick = nil
    lastSeenAt = nil
    meetingSeconds = 0
  }

  private mutating func ingestActive(
    participants: [Participant], speakingIDs: Set<String>, frame: CGRect, now: TimeInterval
  ) -> Set<String> {
    beginReading(frame: frame, at: now)
    status = .active

    var canonical: [String: String] = [:]
    for participant in participants {
      let id = canonicalID(for: participant)
      canonical[participant.id] = id
      names[id] = participant.name
      if !roster.contains(id) { roster.append(id) }
    }
    let marked = Set(speakingIDs.compactMap { canonical[$0] })

    let delta = tick(at: now)
    meetingSeconds += delta

    // 표시가 꺼진 사람은 보류분을 버리고, 다음 발언은 다시 보류부터 시작한다.
    pending = pending.filter { marked.contains($0.key) }
    var nowSpeaking = speaking.intersection(marked)
    var gained: Set<String> = []
    for id in marked {
      if nowSpeaking.contains(id) {
        if delta > 0 {
          seconds[id, default: 0] += delta
          gained.insert(id)
        }
        continue
      }
      let held = pending[id, default: 0] + delta
      if held >= minSpeech {
        pending[id] = nil
        nowSpeaking.insert(id)
        if held > 0 {
          seconds[id, default: 0] += held
          gained.insert(id)
        }
      } else {
        pending[id] = held
      }
    }

    let newlyOver = gained.filter { !alerted.contains($0) && (seconds[$0] ?? 0) > limit }
    alerted.formUnion(newlyOver)

    for id in roster where nowSpeaking.contains(id) && !spokenOrder.contains(id) {
      spokenOrder.append(id)
    }
    speaking = nowSpeaking
    if !nowSpeaking.contains(headlineID ?? ""), let next = spokenOrder.first(where: { nowSpeaking.contains($0) }) {
      headlineID = next
    }
    return newlyOver
  }

  /// 기록에 쓸 ID. 이번이나 예전 읽기 중 한쪽이 이름을 ID로 대신 쓴 경우에만 같은 이름을 같은 사람으로 본다.
  /// 사용자 ID가 서로 다른 동명이인은 합치지 않는다.
  private mutating func canonicalID(for participant: Participant) -> String {
    guard let known = idByName[participant.name] else {
      idByName[participant.name] = participant.id
      return participant.id
    }
    let eitherIsNameFallback = participant.id == participant.name || known == participant.name
    return eitherIsNameFallback ? known : participant.id
  }

  /// 허들 창을 읽은 읽기의 공통 처리. 끝난 허들 뒤의 첫 읽기면 설정에 따라 기록을 지우거나 잇는다.
  private mutating func beginReading(frame: CGRect, at now: TimeInterval) {
    if huddleEnded {
      resumeOrReset(at: now)
      huddleEnded = false
    }
    noHuddleSince = nil
    unreadableSince = nil
    windowFrame = frame
  }

  private mutating func resumeOrReset(at now: TimeInterval) {
    switch rejoinMode {
    case .alwaysReset:
      reset()
    case .alwaysResume:
      break
    case .resumeIfSoon:
      guard let seen = lastSeenAt, now - seen <= Self.rejoinWindow else { return reset() }
      // 회의는 이어졌으므로 나가 있던 시간도 회의 시간에 넣는다.
      meetingSeconds += max(0, now - seen)
    }
  }

  /// 직전 읽기부터 흐른 시간. 간격이 너무 길면 0이다.
  private mutating func tick(at now: TimeInterval) -> TimeInterval {
    defer {
      lastTick = now
      lastSeenAt = now
    }
    guard let last = lastTick, now - last > 0, now - last <= Self.maxGap else { return 0 }
    return now - last
  }

  private mutating func stopClock() {
    lastTick = nil
    speaking = []
    pending = [:]
  }
}
