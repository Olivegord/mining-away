// Lays the thumbnail out from its pieces (owner, Dec 9): the game's clear sky,
// the mesh-gradient title, and the drone cut-outs from
// tools/blender_thumbnail_parts.py. Move a piece by editing LAYOUT.
//
//   swift tools/compose_thumbnail.swift assets/marketing/thumbnail.png
import AppKit
import SwiftUI

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
func img(_ p: String) -> NSImage { NSImage(contentsOf: root.appendingPathComponent(p))! }
// `--icon` lays out the square game icon instead (1024, scale to 512 to upload).
let ICON = CommandLine.arguments.contains("--icon")
let W: CGFloat = ICON ? 1024 : 1920, H: CGFloat = ICON ? 1024 : 1080

// (file, centre x, centre y from the top, height, tilt in degrees, in front of the title)
// The research drone (Twin shell) and the miner (Laser shell), DroneBayView's SHELL_MODEL.
let LAYOUT: [(String, CGFloat, CGFloat, CGFloat, CGFloat, Bool)] = ICON ? [
  // (Owner, Dec 9: "the square is not optically even. put drones smaller and
  // evenly sized": the two mirror through the centre, about the same area.)
  ("assets/marketing/parts/Laser_right.png",  235, 215, 148, 0, false),
  ("assets/marketing/parts/Twin_left.png",    789, 809, 206, 0, false),
] : [
  ("assets/marketing/parts/Laser_right.png",  330, 215, 215, 0, false),
  ("assets/marketing/parts/Twin_left.png",   1745, 885, 350, 0, false),
]
let TITLE = ("assets/marketing/parts/title.png", ICON ? CGFloat(512) : CGFloat(960), ICON ? CGFloat(512) : CGFloat(540), ICON ? CGFloat(900) : CGFloat(1460))  // centre x, y, width

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current!.imageInterpolation = .high
do {  // the sky, filling the frame without stretching
  let sky = img("assets/marketing/game_sky_clear.png"), k = max(W / sky.size.width, H / sky.size.height)
  let sw = sky.size.width * k, sh = sky.size.height * k
  sky.draw(in: NSRect(x: (W - sw) / 2, y: (H - sh) / 2, width: sw, height: sh))
}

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
// "make them swirl into the distance and also have mesh gradients"): from each
// drone a ribbon curls back round a centre, its radius and width shrinking so
// it reads as going away. (drone point, spiral centre, turns, +1 / -1 for the
// way round, width at the drone)
let TRAILS: [(CGPoint, CGPoint, CGFloat, CGFloat, CGFloat)] = ICON ? [
  (CGPoint(x: 232, y: 222), CGPoint(x: 232, y: 420), 0.52, -1, 64),
  (CGPoint(x: 792, y: 802), CGPoint(x: 792, y: 604), 0.52, -1, 64),
] : [
  (CGPoint(x: 320, y: 228), CGPoint(x: 300, y: 600), 0.52, -1, 90),
  (CGPoint(x: 1700, y: 905), CGPoint(x: 1600, y: 690), 0.55, -1, 98),
]
// "nah, somewhere in between" (the arc and the spiral): half a turn or so, the
// radius easing to RADIUS_END of where it started and the width to a point.
let RADIUS_END: CGFloat = 0.42
// The ribbon's colour: a real SwiftUI MeshGradient (as tools/title_mesh.swift),
// fewer colours than the title's: gold, pink, violet and sky. Along the
// ribbon is the mesh's x, across it the mesh's y.
@MainActor func meshImage() -> NSBitmapImageRep {
  func c(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r/255, green: g/255, blue: b/255, opacity: 1) }
  let pts: [SIMD2<Float>] = [
    [0, 0], [0.34, 0], [0.68, 0], [1, 0],
    [0, 0.5], [0.30, 0.62], [0.72, 0.38], [1, 0.5],
    [0, 1], [0.36, 1], [0.66, 1], [1, 1],
  ]
  let cols = [c(255,206,60), c(255,96,170), c(160,104,255), c(90,190,255),
              c(255,120,150), c(255,180,70), c(120,150,255), c(200,110,255),
              c(255,96,170), c(150,110,255), c(80,200,255), c(255,206,60)]
  let v = MeshGradient(width: 4, height: 3, points: pts, colors: cols, background: .black,
                       smoothsColors: true, colorSpace: .perceptual).frame(width: 512, height: 64)
  let r = ImageRenderer(content: v); r.scale = 1
  return NSBitmapImageRep(cgImage: r.cgImage!)
}
let MESH = MainActor.assumeIsolated { meshImage() }
func meshColor(_ u: CGFloat, _ v: CGFloat) -> NSColor {
  let x = min(MESH.pixelsWide - 1, max(0, Int(u * CGFloat(MESH.pixelsWide - 1))))
  let y = min(MESH.pixelsHigh - 1, max(0, Int(v * CGFloat(MESH.pixelsHigh - 1))))
  return MESH.colorAt(x: x, y: y)!
}
// Drawn at twice the size with no anti-aliasing (so no seams between the little
// quads), then scaled down onto the thumbnail, which smooths the edges.
let SS: CGFloat = 2
let layer = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W * SS), pixelsHigh: Int(H * SS), bitsPerSample: 8,
                             samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                             bytesPerRow: 0, bitsPerPixel: 0)!
func trail(_ d: CGPoint, _ c: CGPoint, _ turns: CGFloat, _ way: CGFloat, _ width: CGFloat) {
  let r0 = hypot(d.x - c.x, d.y - c.y), a0 = atan2(d.y - c.y, d.x - c.x)
  let n = 600
  var pts: [CGPoint] = [], wid: [CGFloat] = []
  for i in 0...n {
    let t = CGFloat(i) / CGFloat(n)
    let r = r0 * (1 - (1 - RADIUS_END) * pow(t, 0.9)), a = a0 + way * turns * 2 * .pi * t
    pts.append(CGPoint(x: (c.x + r * cos(a)) * SS, y: (H - (c.y + r * sin(a))) * SS))
    wid.append((width * pow(1 - t, 1.1) + 1.5) * SS)
  }
  let strips = 24
  for i in 0..<n {
    let p0 = pts[max(0, i - 1)], p1 = pts[min(n, i + 1)]
    let l = max(0.001, hypot(p1.x - p0.x, p1.y - p0.y))
    let nx = -(p1.y - p0.y) / l, ny = (p1.x - p0.x) / l
    let q0 = pts[i], q1 = pts[i + 1], w0 = wid[i], w1 = wid[i + 1]
    let u = CGFloat(i) / CGFloat(n)
    for k in 0..<strips {
      let o0 = CGFloat(k) / CGFloat(strips) - 0.5, o1 = CGFloat(k + 1) / CGFloat(strips) - 0.5
      let q = NSBezierPath()
      q.move(to: CGPoint(x: q0.x + nx * w0 * o0, y: q0.y + ny * w0 * o0))
      q.line(to: CGPoint(x: q1.x + nx * w1 * o0, y: q1.y + ny * w1 * o0))
      q.line(to: CGPoint(x: q1.x + nx * w1 * o1, y: q1.y + ny * w1 * o1))
      q.line(to: CGPoint(x: q0.x + nx * w0 * o1, y: q0.y + ny * w0 * o1))
      q.close()
      meshColor(u, (CGFloat(k) + 0.5) / CGFloat(strips)).set()
      q.fill(); q.lineWidth = 1.2; q.stroke()  // (a hair of overlap, so no gaps)
    }
  }
}
// Owner, Dec 9: "make them mostly transparent".
let TRAIL_ALPHA: CGFloat = 0.35
do {
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: layer)
  NSGraphicsContext.current!.shouldAntialias = false
  for (d, c, turns, way, w) in TRAILS { trail(d, c, turns, way, w) }
  NSGraphicsContext.restoreGraphicsState()
  let im = NSImage(size: NSSize(width: W, height: H)); im.addRepresentation(layer)
  im.draw(in: NSRect(x: 0, y: 0, width: W, height: H), from: .zero, operation: .sourceOver, fraction: TRAIL_ALPHA)
}
drones(false)
let t = img(TITLE.0); place(t, TITLE.1, TITLE.2, TITLE.3, TITLE.3 * t.size.height / t.size.width, 0)
drones(true)
NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "thumbnail.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote", out)
