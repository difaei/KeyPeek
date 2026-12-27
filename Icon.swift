import CoreGraphics
import Foundation
import ImageIO

func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor {
  CGColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
}
let space = CGColorSpaceCreateDeviceRGB()
for base in [16, 32, 128, 256, 512] {
  for scale in 1...2 {
    let dim = base * scale
    let c = CGContext(
      data: nil, width: dim, height: dim, bitsPerComponent: 8, bytesPerRow: 0, space: space,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: CGFloat(dim) / 1024, y: CGFloat(dim) / 1024)
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) {
      c.addPath(
        CGPath(
          roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r,
          transform: nil))
    }
    box(96, 96, 832, 832, 182)
    c.clip()
    let gradient = CGGradient(
      colorsSpace: space,
      colors: [rgb(54, 181, 255), rgb(30, 91, 220), rgb(38, 42, 140)] as CFArray,
      locations: [0, 0.55, 1])!
    c.drawLinearGradient(
      gradient, start: CGPoint(x: 245, y: 956), end: CGPoint(x: 780, y: 60),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.setFillColor(rgb(17, 62, 160))
    box(188, 255, 648, 464, 100)
    c.fillPath()
    c.setFillColor(rgb(250, 253, 255))
    box(188, 295, 648, 445, 100)
    c.fillPath()
    c.setFillColor(rgb(35, 94, 202))
    for i in 0..<4 {
      for j in 0..<2 {
        box(CGFloat(265 + 130 * i), CGFloat(503 + 99 * j), 102, 71, 18)
        c.fillPath()
      }
    }
    box(325, 386, 374, 65, 22)
    c.fillPath()
    let suffix = scale == 1 ? "" : "@2x"
    let url = URL(fileURLWithPath: "build/KeyPeek.iconset/icon_\(base)x\(base)\(suffix).png")
    let output = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(output, c.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(output))
  }
}

func pack(_ tag: String, _ payload: Data) -> Data {
  var size = UInt32(payload.count + 8).bigEndian
  return Data(tag.utf8) + withUnsafeBytes(of: &size) { Data($0) } + payload
}
var body = Data()
for (key, size) in [
  ("icp4", 16), ("icp5", 32), ("ic07", 128), ("ic08", 256), ("ic09", 512), ("ic11", 16),
  ("ic12", 32), ("ic13", 128), ("ic14", 256), ("ic10", 512),
] {
  let suffix = key.hasPrefix("ic1") ? "@2x" : ""
  let url = URL(fileURLWithPath: "build/KeyPeek.iconset/icon_\(size)x\(size)\(suffix).png")
  body.append(pack(key, try Data(contentsOf: url)))
}
try pack("icns", body).write(to: URL(fileURLWithPath: "build/KeyPeek.icns"))
