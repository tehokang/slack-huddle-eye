// 앱 아이콘을 그려 .icns로 만든다. 눈 모양 안에 시계 바늘을 넣은 표지다.
// 쓰는 법: swift scripts/make-icon.swift [출력 경로]   (기본: Resources/HuddleEye.icns)
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let output = CommandLine.arguments.count > 1
  ? URL(fileURLWithPath: CommandLine.arguments[1])
  : root.appendingPathComponent("Resources/HuddleEye.icns")

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
  CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}

/// 1024 기준 좌표로 그린 뒤 size에 맞게 줄인다.
func draw(size: Int) -> CGImage {
  let space = CGColorSpace(name: CGColorSpace.sRGB)!
  let context = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
  )!
  let scale = CGFloat(size) / 1024
  context.scaleBy(x: scale, y: scale)
  context.setShouldAntialias(true)

  // 바탕: macOS 아이콘 격자(824 상자, 반경 약 185)에 맞춘 둥근 사각형.
  let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
  let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
  context.saveGState()
  context.addPath(tilePath)
  context.clip()
  let gradient = CGGradient(
    colorsSpace: space, colors: [color(0.16, 0.62, 0.70), color(0.05, 0.22, 0.36)] as CFArray, locations: [0, 1]
  )!
  context.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
  context.restoreGState()

  // 눈 테두리(아몬드꼴).
  let center = CGPoint(x: 512, y: 512)
  let eye = CGMutablePath()
  eye.move(to: CGPoint(x: 202, y: 512))
  eye.addQuadCurve(to: CGPoint(x: 822, y: 512), control: CGPoint(x: 512, y: 862))
  eye.addQuadCurve(to: CGPoint(x: 202, y: 512), control: CGPoint(x: 512, y: 162))
  eye.closeSubpath()
  context.addPath(eye)
  context.setFillColor(color(0.97, 0.98, 0.99))
  context.fillPath()

  // 눈동자이자 시계판.
  context.setFillColor(color(0.06, 0.29, 0.42))
  context.fillEllipse(in: CGRect(x: center.x - 138, y: center.y - 138, width: 276, height: 276))

  // 시계 바늘: 분침은 12시, 시침은 2시 방향.
  context.setStrokeColor(color(0.97, 0.98, 0.99))
  context.setLineCap(.round)
  context.setLineWidth(26)
  context.move(to: center)
  context.addLine(to: CGPoint(x: center.x, y: center.y + 100))
  context.strokePath()
  let hourAngle = CGFloat.pi / 2 - CGFloat.pi / 3
  context.move(to: center)
  context.addLine(to: CGPoint(x: center.x + cos(hourAngle) * 70, y: center.y + sin(hourAngle) * 70))
  context.strokePath()
  context.setFillColor(color(0.97, 0.98, 0.99))
  context.fillEllipse(in: CGRect(x: center.x - 20, y: center.y - 20, width: 40, height: 40))

  return context.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) {
  let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(destination, image, nil)
  guard CGImageDestinationFinalize(destination) else { fatalError("PNG를 쓰지 못함: \(url.path)") }
}

let iconset = FileManager.default.temporaryDirectory
  .appendingPathComponent("HuddleEye-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }

for points in [16, 32, 128, 256, 512] {
  writePNG(draw(size: points), to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
  writePNG(draw(size: points * 2), to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}

try FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil 실패: \(iconutil.terminationStatus)") }
print(output.path)
