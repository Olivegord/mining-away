// Lays the thumbnail out from its pieces (owner, Dec 9): the game's clear sky,
// the mesh-gradient title, and the drone cut-outs from
// tools/blender_thumbnail_parts.py. Move a piece by editing LAYOUT.
//
//   swift tools/compose_thumbnail.swift assets/marketing/thumbnail.png
import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
func img(_ p: String) -> NSImage { NSImage(contentsOf: root.appendingPathComponent(p))! }
let W: CGFloat = 1920, H: CGFloat = 1080

// (file, centre x, centre y from the top, height, tilt in degrees)
let LAYOUT: [(String, CGFloat, CGFloat, CGFloat, CGFloat)] = [
  ("assets/marketing/parts/Shard_right.png",  235, 250, 300, -10),
  ("assets/marketing/parts/Laser_left.png",  1690, 190, 190,  9),
  ("assets/marketing/parts/Plated_right.png", 330, 800, 420,  -7),
  ("assets/marketing/parts/Twin_left.png",   1660, 845, 390,   6),
  ("assets/marketing/parts/Puller_right.png", 960, 905, 250,  -4),
]
let TITLE = ("assets/marketing/parts/title.png", CGFloat(960), CGFloat(360), CGFloat(1420))  // centre x, y, width

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current!.imageInterpolation = .high
img("assets/marketing/game_sky_clear.png").draw(in: NSRect(x: 0, y: 0, width: W, height: H))

func place(_ im: NSImage, _ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ deg: CGFloat) {
  let t = NSAffineTransform(); t.translateX(by: cx, yBy: H - cy); t.rotate(byDegrees: -deg)
  NSGraphicsContext.saveGraphicsState(); t.concat()
  im.draw(in: NSRect(x: -w / 2, y: -h / 2, width: w, height: h))
  NSGraphicsContext.restoreGraphicsState()
}
for (file, x, y, h, deg) in LAYOUT {
  let im = img(file); place(im, x, y, h * im.size.width / im.size.height, h, deg)
}
let t = img(TITLE.0); place(t, TITLE.1, TITLE.2, TITLE.3, TITLE.3 * t.size.height / t.size.width, 0)
// Shines: four-point sparkles on the title's corners (x, y from the top, size).
let SPARKLES: [(CGFloat, CGFloat, CGFloat)] = [
  (520, 190, 70), (1385, 140, 46), (290, 470, 40), (1650, 430, 76), (905, 600, 30),
]
func sparkle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
  let y = H - cy, w = r * 0.2
  let p = NSBezierPath()
  p.move(to: NSPoint(x: cx, y: y + r))
  p.curve(to: NSPoint(x: cx + r, y: y), controlPoint1: NSPoint(x: cx + w, y: y + w), controlPoint2: NSPoint(x: cx + w, y: y + w))
  p.curve(to: NSPoint(x: cx, y: y - r), controlPoint1: NSPoint(x: cx + w, y: y - w), controlPoint2: NSPoint(x: cx + w, y: y - w))
  p.curve(to: NSPoint(x: cx - r, y: y), controlPoint1: NSPoint(x: cx - w, y: y - w), controlPoint2: NSPoint(x: cx - w, y: y - w))
  p.curve(to: NSPoint(x: cx, y: y + r), controlPoint1: NSPoint(x: cx - w, y: y + w), controlPoint2: NSPoint(x: cx - w, y: y + w))
  p.close()
  NSColor(srgbRed: 0.01, green: 0.01, blue: 0.02, alpha: 1).setStroke(); p.lineWidth = max(5, r * 0.16); p.lineJoinStyle = .round; p.stroke()
  NSColor.white.setFill(); p.fill()
}
for (x, y, r) in SPARKLES { sparkle(x, y, r) }
NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "thumbnail.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote", out)
