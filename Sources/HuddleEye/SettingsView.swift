import AppKit
import HuddleEyeCore
import ServiceManagement
import SwiftUI

struct SettingsView: View {
  @ObservedObject var store: SettingsStore
  @State private var loginStatus = LoginItem.status
  @State private var loginError = false

  private typealias CoreSettings = HuddleEyeCore.Settings

  var body: some View {
    Form {
      Section(Strings.text(.sectionTime)) {
        LabeledContent(Strings.text(.limit)) {
          HStack(spacing: 4) {
            numberField(limitMinutes, range: 0...60)
            Text(Strings.text(.minutesUnit))
            numberField(limitSeconds, range: 0...59)
            Text(Strings.text(.secondsUnit))
          }
        }
        LabeledContent(Strings.text(.meetingGoal)) {
          HStack(spacing: 4) {
            if let goal = store.settings.meetingGoal {
              numberField(goalMinutes(goal), range: 1...180)
              Text(Strings.text(.minutesUnit))
            } else {
              Text(Strings.text(.off)).foregroundStyle(.secondary)
            }
            Toggle("", isOn: goalEnabled).labelsHidden().toggleStyle(.switch).controlSize(.small)
          }
        }
        LabeledContent(Strings.text(.minSpeech)) {
          HStack(spacing: 4) {
            if store.settings.minSpeech > 0 {
              HStack(spacing: 2) {
                TextField("", value: minSpeechSeconds, format: .number.precision(.fractionLength(0...1)))
                  .labelsHidden()
                  .multilineTextAlignment(.trailing)
                  .frame(width: 44)
                Stepper("", value: minSpeechSeconds, in: Self.minSpeechStep...CoreSettings.minSpeechRange.upperBound, step: Self.minSpeechStep)
                  .labelsHidden()
              }
              Text(Strings.text(.secondsUnit))
            } else {
              Text(Strings.text(.off)).foregroundStyle(.secondary)
            }
            Toggle("", isOn: minSpeechEnabled).labelsHidden().toggleStyle(.switch).controlSize(.small)
          }
        }
        VStack(alignment: .leading, spacing: 2) {
          Picker(Strings.text(.rejoinMode), selection: $store.settings.rejoinMode) {
            Text(Strings.text(.rejoinResumeIfSoon)).tag(RejoinMode.resumeIfSoon)
            Text(Strings.text(.rejoinAlwaysReset)).tag(RejoinMode.alwaysReset)
            Text(Strings.text(.rejoinAlwaysResume)).tag(RejoinMode.alwaysResume)
          }
          Text(Strings.text(.rejoinHint)).font(.caption).foregroundStyle(.secondary)
        }
      }

      Section(Strings.text(.sectionDisplay)) {
        Picker(Strings.text(.listMode), selection: $store.settings.listMode) {
          Text(Strings.text(.listAll)).tag(ListMode.all)
          Text(Strings.text(.listSpokenOnly)).tag(ListMode.spokenOnly)
          Text(Strings.text(.listCurrentOnly)).tag(ListMode.currentOnly)
        }
        Toggle(Strings.text(.showShare), isOn: $store.settings.showShare)
        LabeledContent(Strings.text(.textSize)) {
          HStack(spacing: 8) {
            Slider(value: $store.settings.textScale, in: CoreSettings.textScaleRange, step: 0.1)
              .labelsHidden()
              .frame(width: 160)
            Text("\(Int((store.settings.textScale * 100).rounded()))%")
              .monospacedDigit()
              .frame(width: 44, alignment: .trailing)
          }
        }
        VStack(alignment: .leading, spacing: 2) {
          Toggle(Strings.text(.hideFromCapture), isOn: $store.settings.hideFromCapture)
          Text(Strings.text(.hideFromCaptureHint)).font(.caption).foregroundStyle(.secondary)
        }
      }

      Section(Strings.text(.sectionAlerts)) {
        Toggle(Strings.text(.alertFlash), isOn: $store.settings.alertFlash)
        Toggle(Strings.text(.alertSound), isOn: $store.settings.alertSound)
      }

      Section(Strings.text(.sectionGeneral)) {
        VStack(alignment: .leading, spacing: 2) {
          Toggle(Strings.text(.launchAtLogin), isOn: launchAtLogin)
            .disabled(!LoginItem.isAvailable)
          if let note = loginNote {
            Text(note).font(.caption).foregroundStyle(.secondary)
          }
        }
      }
    }
    .formStyle(.grouped)
    .frame(width: 440)
    .fixedSize(horizontal: false, vertical: true)
    .onAppear { loginStatus = LoginItem.status }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
      loginStatus = LoginItem.status
    }
  }

  // MARK: - 값 묶기

  private func numberField(_ value: Binding<Int>, range: ClosedRange<Int>) -> some View {
    HStack(spacing: 2) {
      TextField("", value: value, format: .number)
        .labelsHidden()
        .multilineTextAlignment(.trailing)
        .frame(width: 44)
      Stepper("", value: value, in: range).labelsHidden()
    }
  }

  private var limitMinutes: Binding<Int> {
    Binding(
      get: { Int(store.settings.limit) / 60 },
      set: { setLimit(minutes: $0, seconds: Int(store.settings.limit) % 60) }
    )
  }

  private var limitSeconds: Binding<Int> {
    Binding(
      get: { Int(store.settings.limit) % 60 },
      set: { setLimit(minutes: Int(store.settings.limit) / 60, seconds: $0) }
    )
  }

  private func setLimit(minutes: Int, seconds: Int) {
    let range = CoreSettings.limitRange
    let total = TimeInterval(max(0, minutes) * 60 + min(max(0, seconds), 59))
    store.settings.limit = min(max(total, range.lowerBound), range.upperBound)
  }

  private var goalEnabled: Binding<Bool> {
    Binding(
      get: { store.settings.meetingGoal != nil },
      set: { store.settings.meetingGoal = $0 ? CoreSettings().meetingGoal : nil }
    )
  }

  private func goalMinutes(_ goal: TimeInterval) -> Binding<Int> {
    Binding(
      get: { Int(goal) / 60 },
      set: {
        let range = CoreSettings.meetingGoalRange
        store.settings.meetingGoal = min(max(TimeInterval($0 * 60), range.lowerBound), range.upperBound)
      }
    )
  }

  private static let minSpeechStep: TimeInterval = 0.1

  private var minSpeechEnabled: Binding<Bool> {
    Binding(
      get: { store.settings.minSpeech > 0 },
      set: { store.settings.minSpeech = $0 ? CoreSettings().minSpeech : 0 }
    )
  }

  /// 0.1초 단위로 맞추고, 켜져 있는 동안에는 0이 되지 않게 한다.
  private var minSpeechSeconds: Binding<TimeInterval> {
    Binding(
      get: { store.settings.minSpeech },
      set: {
        let rounded = ($0 / Self.minSpeechStep).rounded() * Self.minSpeechStep
        store.settings.minSpeech = min(max(rounded, Self.minSpeechStep), CoreSettings.minSpeechRange.upperBound)
      }
    )
  }

  private var launchAtLogin: Binding<Bool> {
    Binding(
      get: { loginStatus == .enabled || loginStatus == .requiresApproval },
      set: { enabled in
        do {
          try LoginItem.setEnabled(enabled)
          loginError = false
        } catch {
          loginError = true
        }
        loginStatus = LoginItem.status
      }
    )
  }

  private var loginNote: String? {
    if !LoginItem.isAvailable { return Strings.text(.launchUnavailable) }
    if loginError { return Strings.text(.launchFailed) }
    if loginStatus == .requiresApproval { return Strings.text(.launchNeedsApproval) }
    return nil
  }
}

/// 설정 창. 닫아도 없애지 않고 다시 연다.
final class SettingsWindowController {
  private let window: NSWindow

  init(store: SettingsStore) {
    let hosting = NSHostingController(rootView: SettingsView(store: store))
    hosting.sizingOptions = .preferredContentSize
    window = NSWindow(contentViewController: hosting)
    window.title = Strings.text(.settingsTitle)
    window.styleMask = [.titled, .closable]
    window.isReleasedWhenClosed = false
  }

  func show() {
    if !window.isVisible { window.center() }
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }
}
