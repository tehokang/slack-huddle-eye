import AppKit
import HuddleEyeCore
import SwiftUI

struct HUDView: View {
  @ObservedObject var model: HUDModel

  var body: some View {
    VStack(alignment: .leading, spacing: 6 * scale) {
      content
    }
    .padding(12 * scale)
    .frame(width: 260 * scale, alignment: .leading)
    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
  }

  /// 설정의 글자 크기 배율. 글자와 함께 창 너비·여백도 같이 키운다.
  private var scale: CGFloat { CGFloat(model.textScale) }
  private var headlineFont: Font { .system(size: 13 * scale, weight: .bold) }
  private var bodyFont: Font { .system(size: 13 * scale) }
  private var captionFont: Font { .system(size: 10 * scale) }

  @ViewBuilder private var content: some View {
    switch model.status {
    case .idle:
      if model.idleNotice {
        Text(Strings.text(.noHuddleNow)).font(headlineFont)
        Text(Strings.text(.noHuddleHint)).font(captionFont).foregroundStyle(.secondary)
      }
    case .noPermission:
      Text(Strings.text(.needPermission)).font(headlineFont)
      Text(Strings.text(.permissionHint)).font(captionFont).foregroundStyle(.secondary)
      Button(Strings.text(.openSystemSettings)) { openAccessibilitySettings() }.font(bodyFont)
    case .unreadable:
      Text(Strings.text(.unreadable)).font(headlineFont)
      Text(Strings.text(.unreadableHint)).font(captionFont).foregroundStyle(.secondary)
    case .speakersHidden:
      Label(Strings.text(.speakersHidden), systemImage: "pause.circle").font(captionFont).bold()
      Text(Strings.text(.speakersHiddenHint)).font(captionFont).foregroundStyle(.secondary)
      if model.headline != nil {
        Divider()
        speakerRows
      }
      Divider()
      meetingLine
    case .active:
      speakerRows
      Divider()
      meetingLine
    }
  }

  @ViewBuilder private var speakerRows: some View {
    if let headline = model.headline {
      row(headline, isHeadline: true)
    } else {
      Text(Strings.text(.noSpeechYet)).font(headlineFont).foregroundStyle(.secondary)
    }
    if !model.others.isEmpty {
      Divider()
      ForEach(model.others, id: \.id) { row($0, isHeadline: false) }
    }
  }

  private func row(_ speaker: SpeakerTime, isHeadline: Bool) -> some View {
    let state = LimitState.evaluate(seconds: speaker.seconds, limit: model.limit)
    return VStack(alignment: .leading, spacing: 3 * scale) {
      HStack(spacing: 6 * scale) {
        Circle()
          .fill(speaker.isSpeaking ? Color.green : Color.clear)
          .frame(width: 8 * scale, height: 8 * scale)
        Text(speaker.name)
          .lineLimit(1)
          .truncationMode(.tail)
        Spacer(minLength: 8)
        Text(
          isHeadline
            ? "\(TimeText.short(speaker.seconds)) / \(TimeText.short(model.limit))" : TimeText.short(speaker.seconds)
        )
        .monospacedDigit()
        if state == .over {
          Text(Strings.text(.over)).font(captionFont).bold()
        }
      }
      if model.showShare {
        ShareBar(share: speaker.share, color: color(for: state))
          .frame(height: 3 * scale)
          .padding(.leading, 14 * scale)
      }
    }
    .font(isHeadline ? headlineFont : bodyFont)
    .foregroundStyle(color(for: state))
    .opacity(isHeadline && !speaker.isSpeaking ? 0.5 : 1)
    .background(FlashBackground(isFlashing: model.flashing.contains(speaker.id)))
  }

  private var meetingLine: some View {
    let elapsed = TimeText.padded(model.meetingSeconds)
    let text: String
    let state: LimitState
    if let goal = model.meetingGoal {
      text = "\(Strings.text(.meeting)) \(elapsed) / \(TimeText.padded(goal))"
      state = LimitState.evaluate(seconds: model.meetingSeconds, limit: goal)
    } else {
      text = "\(Strings.text(.meeting)) \(elapsed)"
      state = .normal
    }
    return Text(text)
      .font(captionFont)
      .monospacedDigit()
      .foregroundStyle(state == .normal ? Color.secondary : color(for: state))
  }

  private func color(for state: LimitState) -> Color {
    switch state {
    case .normal: return .primary
    case .warning: return .yellow
    case .over: return .red
    }
  }

  private func openAccessibilitySettings() {
    guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    else { return }
    NSWorkspace.shared.open(url)
  }
}

/// 발언 비율을 그리는 얇은 막대.
private struct ShareBar: View {
  let share: Double
  let color: Color

  var body: some View {
    GeometryReader { geometry in
      ZStack(alignment: .leading) {
        Capsule().fill(Color.primary.opacity(0.12))
        Capsule()
          .fill(color.opacity(0.8))
          .frame(width: geometry.size.width * min(max(share, 0), 1))
      }
    }
  }
}

/// 제한을 처음 넘은 줄을 잠깐 깜빡인다.
private struct FlashBackground: View {
  let isFlashing: Bool

  var body: some View {
    if isFlashing {
      TimelineView(.periodic(from: .now, by: 0.25)) { context in
        let on = Int(context.date.timeIntervalSinceReferenceDate / 0.25) % 2 == 0
        RoundedRectangle(cornerRadius: 4)
          .fill(Color.red.opacity(on ? 0.35 : 0))
          .padding(-3)
      }
    }
  }
}
