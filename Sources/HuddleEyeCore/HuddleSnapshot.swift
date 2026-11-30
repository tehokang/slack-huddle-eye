import CoreGraphics
import Foundation

/// 허들 참가자 한 명. id는 슬랙 사용자 ID이고, 못 읽으면 이름을 대신 쓴다.
public struct Participant: Equatable, Hashable {
  public let id: String
  public let name: String

  public init(id: String, name: String) {
    self.id = id
    self.name = name
  }
}

/// 슬랙 허들 창을 한 번 읽은 결과.
public enum HuddleSnapshot: Equatable {
  /// 접근성 권한이 없다.
  case noPermission
  /// 슬랙이 꺼져 있거나 허들 창이 없다.
  case noHuddle
  /// 허들 창은 있는데 참가자 타일을 하나도 찾지 못했다.
  case unreadable
  /// 허들 창은 있는데 공유 화면을 크게 보는 중이라 슬랙이 참가자 타일을 그리지 않는다.
  case speakersHidden(windowFrame: CGRect)
  /// windowFrame은 접근성 좌표(주 화면 왼쪽 위가 원점)다.
  case active(participants: [Participant], speakingIDs: Set<String>, windowFrame: CGRect)
}
