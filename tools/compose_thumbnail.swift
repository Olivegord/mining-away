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
  ("assets/marketing/parts/Laser_left.png",  1560, 215, 300, 0, false),
  ("assets/marketing/parts/Twin_right.png",   320, 815, 500, 0, false),
]
let TITLE = ("assets/marketing/parts/title.png", CGFloat(1010), CGFloat(430), CGFloat(1460))  // centre x, y, width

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
drones(false)
let t = img(TITLE.0); place(t, TITLE.1, TITLE.2, TITLE.3, TITLE.3 * t.size.height / t.size.width, 0)
drones(true)
NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "thumbnail.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote", out)
