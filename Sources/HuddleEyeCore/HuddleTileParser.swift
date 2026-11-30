import Foundation

/// 슬랙 허들 타일의 접근성 문자열을 해석한다.
/// 슬랙 내부 이름은 여기에만 둔다. 슬랙이 업데이트로 이름을 바꾸면 이 파일을 고친다.
public enum HuddleTileParser {
  /// 허들 영역 전체를 감싸는 요소의 클래스.
  public static let huddleRootClass = "p-view_contents--huddle"
  /// 참가자 타일의 클래스.
  public static let tileClass = "p-huddle_peer_tile"
  /// 말하는 동안 타일 아래 요소에 붙는 클래스.
  public static let activeSpeakerClass = "p-huddle_peer_tile__overlay--active_speaker"

  /// 참가자 타일을 담는 격자의 클래스. 공유 화면을 크게 보면 격자가 허들 영역 밖 옆 칸으로 옮겨 간다.
  public static let gridClass = "p-huddle_grid_component"
  /// 공유 화면을 크게 볼 때 그 화면을 감싸는 요소의 클래스. 이 보기에는 참가자 타일이 없다.
  public static let expandedShareClass = "p-huddle_content_active_view__active_screenshare"

  /// 타일 설명의 언어별 틀(앞말, 뒷말). 한국어는 실측했고, 영어는 추정이라 실측이 필요하다.
  private static let profileTemplates: [(prefix: String, suffix: String)] = [
    ("", "의 프로필 보기"),
    ("View ", "’s profile"),
    ("View ", "'s profile"),
  ]
  private static let userIDPattern = "[UW][A-Z0-9]{7,}"

  /// 타일의 AXDOMIdentifier와 AXDescription에서 참가자를 만든다. 둘 다 쓸 수 없으면 nil.
  public static func participant(domIdentifier: String?, description: String?) -> Participant? {
    let name = displayName(from: description)
    guard let id = userID(from: domIdentifier) ?? name else { return nil }
    return Participant(id: id, name: name ?? id)
  }

  /// "huddle-grid-gridcell-self_U01ABCDE2FG" → "U01ABCDE2FG"
  static func userID(from domIdentifier: String?) -> String? {
    guard let text = domIdentifier, let regex = try? NSRegularExpression(pattern: userIDPattern) else { return nil }
    let range = NSRange(text.startIndex..., in: text)
    guard let match = regex.matches(in: text, range: range).last, let found = Range(match.range, in: text) else {
      return nil
    }
    return String(text[found])
  }

  /// "홍길동(개발)의 프로필 보기" → "홍길동(개발)", "View Jane’s profile" → "Jane". 어느 틀에도 맞지 않으면 원문을 돌려준다.
  static func displayName(from description: String?) -> String? {
    guard let text = description?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
    for template in profileTemplates where text.hasPrefix(template.prefix) && text.hasSuffix(template.suffix) {
      guard text.count > template.prefix.count + template.suffix.count else { continue }
      let name = text.dropFirst(template.prefix.count).dropLast(template.suffix.count)
      let trimmed = name.trimmingCharacters(in: .whitespaces)
      if !trimmed.isEmpty { return trimmed }
    }
    return text
  }
}
