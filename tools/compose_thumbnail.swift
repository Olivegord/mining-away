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
// Flight paths (owner, Dec 9: "give them rainbow trails like a flight path";
// "make sure they come from the bottom and actual arcs"): a gradient ribbon on
// an arc from below the frame to the drone, thin at its tail, full at the drone. (start, control 1, control 2, end, width)
let TRAILS: [(CGPoint, CGPoint, CGPoint, CGPoint, CGFloat)] = [
  (CGPoint(x: 330, y: 1150), CGPoint(x: 10, y: 820), CGPoint(x: 40, y: 330), CGPoint(x: 320, y: 225), 88),
  (CGPoint(x: 1240, y: 1150), CGPoint(x: 1400, y: 930), CGPoint(x: 1580, y: 880), CGPoint(x: 1750, y: 895), 96),
]
// Owner, Dec 9: "use gradients, and less colors": gold, pink and violet (the
// title's), blended smoothly across the ribbon.
let RAINBOW: [(CGFloat, CGFloat, CGFloat)] = [(1, 0.80, 0.18), (1, 0.33, 0.64), (0.47, 0.42, 1)]
func blend(_ f: CGFloat) -> (CGFloat, CGFloat, CGFloat) {
  let x = f * CGFloat(RAINBOW.count - 1), i = min(RAINBOW.count - 2, Int(x)), t = x - CGFloat(i)
  let a = RAINBOW[i], b = RAINBOW[i + 1]
  return (a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t)
}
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
  let STRIPS = 40, bands = CGFloat(STRIPS)
  func edge(_ i: Int, _ o: CGFloat) -> CGPoint {
    let w = width * (0.25 + 0.75 * CGFloat(i) / CGFloat(n))
    return CGPoint(x: pts[i].x + nor[i].x * w * o, y: pts[i].y + nor[i].y * w * o)
  }
  // (Inner strips without anti-aliasing, so their seams can't show; the two
  // outer strips last, anti-aliased, for smooth edges.)
  let order = Array(1..<(STRIPS - 1)) + [0, STRIPS - 1]
  for k in order {
    NSGraphicsContext.current!.shouldAntialias = (k == 0 || k == STRIPS - 1)
    let col = blend((CGFloat(k) + 0.5) / bands)
    let o0 = CGFloat(k) / bands - 0.5, o1 = CGFloat(k + 1) / bands - 0.5
    let q = NSBezierPath(); q.move(to: edge(0, o0))
    for i in 1...n { q.line(to: edge(i, o0)) }
    for i in stride(from: n, through: 0, by: -1) { q.line(to: edge(i, o1 + (k + 1 < STRIPS ? 0.006 : 0))) }
    q.close()
    NSColor(srgbRed: col.0, green: col.1, blue: col.2, alpha: 1).setFill(); q.fill()
  }
  NSGraphicsContext.current!.shouldAntialias = true
}
// Owner, Dec 9: "make them mostly transparent": drawn as one layer, then faded.
let TRAIL_ALPHA: CGFloat = 0.35
do {
  let cg = NSGraphicsContext.current!.cgContext
  cg.setAlpha(TRAIL_ALPHA); cg.beginTransparencyLayer(auxiliaryInfo: nil)
  for (a, b, c, d, w) in TRAILS { trail(a, b, c, d, w) }
  cg.endTransparencyLayer(); cg.setAlpha(1)
}
drones(false)
let t = img(TITLE.0); place(t, TITLE.1, TITLE.2, TITLE.3, TITLE.3 * t.size.height / t.size.width, 0)
drones(true)
NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "thumbnail.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote", out)
