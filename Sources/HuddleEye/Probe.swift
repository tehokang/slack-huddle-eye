import Foundation
import HuddleEyeCore

/// `--probe`: HUD 없이 0.25초마다 읽은 결과를 15초 동안 출력한다. 슬랙 구조가 바뀌었는지 확인할 때 쓴다.
func runProbe() -> Never {
  let reader = HuddleReader()
  for _ in 0..<60 {
    let started = ProcessInfo.processInfo.systemUptime
    let snapshot = reader.read()
    let elapsedMs = Int((ProcessInfo.processInfo.systemUptime - started) * 1000)
    print("[\(elapsedMs)ms] \(describe(snapshot))")
    Thread.sleep(forTimeInterval: 0.25)
  }
  exit(0)
}

private func describe(_ snapshot: HuddleSnapshot) -> String {
  switch snapshot {
  case .noPermission: return Strings.text(.probeNoPermission)
  case .noHuddle: return Strings.text(.probeNoHuddle)
  case .unreadable: return Strings.text(.probeUnreadable)
  case .speakersHidden: return Strings.text(.probeSpeakersHidden)
  case let .active(participants, speakingIDs, frame):
    let names = participants.map { speakingIDs.contains($0.id) ? "●\($0.name)" : $0.name }
    let count = Strings.text(.probeActive, String(participants.count))
    return "\(count) [\(names.joined(separator: ", "))] \(Int(frame.width))x\(Int(frame.height))"
  }
}
