// Lays the thumbnail out from its pieces (owner, Dec 9): the game's clear sky,
// the mesh-gradient title, and the drone cut-outs from
// tools/blender_thumbnail_parts.py. Move a piece by editing LAYOUT.
//
//   swift tools/compose_thumbnail.swift assets/marketing/thumbnail.png
import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
func img(_ p: String) -> NSImage { NSImage(contentsOf: root.appendingPathComponent(p))! }
let W: CGFloat = 1920, H: CGFloat = 1080

// (file, centre x, centre y from the top, height, tilt in degrees, in front of the title)
// The research drone (Twin shell) and the miner (Laser shell), DroneBayView's SHELL_MODEL.
let LAYOUT: [(String, CGFloat, CGFloat, CGFloat, CGFloat, Bool)] = [
  ("assets/marketing/parts/Laser_right.png",  330, 215, 215, 0, false),
  ("assets/marketing/parts/Twin_left.png",   1745, 885, 350, 0, false),
]
let TITLE = ("assets/marketing/parts/title.png", CGFloat(960), CGFloat(540), CGFloat(1460))  // centre x, y, width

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
func drones(_ front: Bool) {
  for (file, x, y, h, deg, f) in LAYOUT where f == front {
    let im = img(file); place(im, x, y, h * im.size.width / im.size.height, h, deg)
  }
}
// Flight paths (owner, Dec 9: "give them rainbow trails like a flight path"): a
// rainbow ribbon on a cubic curve from off-screen to the drone, thin and faint
// at its tail, full at the drone. (start, control 1, control 2, end, width)
let TRAILS: [(CGPoint, CGPoint, CGPoint, CGPoint, CGFloat)] = [
  (CGPoint(x: -140, y: 960), CGPoint(x: 330, y: 980), CGPoint(x: -20, y: 330), CGPoint(x: 320, y: 225), 92),
  (CGPoint(x: 2060, y: 110), CGPoint(x: 1560, y: 120), CGPoint(x: 2010, y: 760), CGPoint(x: 1750, y: 890), 104),
]
let RAINBOW: [(CGFloat, CGFloat, CGFloat)] = [
  (1, 0.30, 0.42), (1, 0.62, 0.16), (1, 0.88, 0.2), (0.4, 0.88, 0.36), (0.25, 0.68, 1), (0.62, 0.4, 1),
]
func trail(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint, _ width: CGFloat) {
  func at(_ t: CGFloat) -> CGPoint {
    let u = 1 - t
    let x = u*u*u*a.x + 3*u*u*t*b.x + 3*u*t*t*c.x + t*t*t*d.x
    let y = u*u*u*a.y + 3*u*u*t*b.y + 3*u*t*t*c.y + t*t*t*d.y
    return CGPoint(x: x, y: H - y)
  }
  let n = 240
  var pts: [CGPoint] = [], nor: [CGPoint] = []
  for i in 0...n { pts.append(at(CGFloat(i) / CGFloat(n))) }
  for i in 0...n {
    let p0 = pts[max(0, i - 1)], p1 = pts[min(n, i + 1)]
    let dx = p1.x - p0.x, dy = p1.y - p0.y, l = max(0.001, (dx*dx + dy*dy).squareRoot())
    nor.append(CGPoint(x: -dy / l, y: dx / l))
  }
  // One smooth shape per colour band, tapering from a quarter width at the
  // tail (off-screen) to full width at the drone.
  let bands = CGFloat(RAINBOW.count)
  func edge(_ i: Int, _ o: CGFloat) -> CGPoint {
    let w = width * (0.25 + 0.75 * CGFloat(i) / CGFloat(n))
    return CGPoint(x: pts[i].x + nor[i].x * w * o, y: pts[i].y + nor[i].y * w * o)
  }
  for (k, col) in RAINBOW.enumerated() {
    let o0 = CGFloat(k) / bands - 0.5, o1 = CGFloat(k + 1) / bands - 0.5
    let q = NSBezierPath(); q.move(to: edge(0, o0))
    for i in 1...n { q.line(to: edge(i, o0)) }
    for i in stride(from: n, through: 0, by: -1) { q.line(to: edge(i, o1 + (k + 1 < RAINBOW.count ? 0.004 : 0))) }
    q.close()
    NSColor(srgbRed: col.0, green: col.1, blue: col.2, alpha: 1).setFill(); q.fill()
  }
}
for (a, b, c, d, w) in TRAILS { trail(a, b, c, d, w) }
drones(false)
let t = img(TITLE.0); place(t, TITLE.1, TITLE.2, TITLE.3, TITLE.3 * t.size.height / t.size.width, 0)
drones(true)
NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "thumbnail.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote", out)
