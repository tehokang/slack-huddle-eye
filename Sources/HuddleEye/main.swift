import AppKit

if CommandLine.arguments.contains("--probe") {
  runProbe()
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// Dock 아이콘 없이 메뉴 막대에만 둔다.
app.setActivationPolicy(.accessory)
app.run()
