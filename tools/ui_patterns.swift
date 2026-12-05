// The textures behind the UI's main surfaces (owner, Dec 4: "the main thing is
// the texture behind the buttons. make it applicable to the ui. for example
// the settings button bg has gears. additionally the buttons have those
// diagonal lines"; then: "they are not a pattern. there are a few and variable
// width. they are reflections"; "the other patterns are more dense and not
// multicolored").
//
// White on clear, so Flat.depth can tint and fade each over any colour:
//   shine    the reflections: five steep streaks of different widths, one
//            512 x 256 image, never tiled
//   glow     the light that wraps the inside of a surface (128 px, nine-sliced)
//   diamonds a dense halftone lattice (256 px tile); its fade from a button's
//            ends is done in game
//   gears    the Gear Shop's title bar: eight gears packed in a 256 px tile
//   cubes    the Drone Bay's title bar (a drone is a cube), one tone
//
//   swift tools/ui_patterns.swift assets/pattern
import AppKit
import CoreGraphics

let N = 256
func canvas(_ draw: (CGContext) -> Void, _ path: String, width: Int = N, height: Int = N) {
  let cs = CGColorSpace(name: CGColorSpace.sRGB)!
  let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.setShouldAntialias(true)
  draw(ctx)
  let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
func white(_ a: CGFloat) -> CGColor { CGColor(srgbRed: 1, green: 1, blue: 1, alpha: a) }

// The inner glow: light that wraps the inside of a surface, strongest at the
// edge and gone 28 px in. 128 px, nine-sliced in game (centre 32..96) so it
// wraps any size with square corners.
func glow(_ c: CGContext) {
  c.setShouldAntialias(false)
  let reach = 28
  for d in 0..<reach {
    let t = 1 - CGFloat(d) / CGFloat(reach)
    c.setStrokeColor(white(t * t)); c.setLineWidth(1)
    c.stroke(CGRect(x: CGFloat(d) + 0.5, y: CGFloat(d) + 0.5, width: 127 - 2 * CGFloat(d), height: 127 - 2 * CGFloat(d)))
  }
}

// The reflections: a few streaks of light, each its own width and strength,
// standing steep (leaning 18 degrees). One image, shown once in the middle of
// a surface.
func shine(_ c: CGContext) {
  let lean = CGFloat(N) * tan(18 * .pi / 180)
  func band(_ x: CGFloat, _ w: CGFloat, _ a: CGFloat) {
    c.beginPath()
    c.move(to: CGPoint(x: x, y: 0)); c.addLine(to: CGPoint(x: x + w, y: 0))
    c.addLine(to: CGPoint(x: x + w + lean, y: CGFloat(N))); c.addLine(to: CGPoint(x: x + lean, y: CGFloat(N)))
    c.closePath(); c.setFillColor(white(a)); c.fillPath()
  }
  band(36, 74, 1); band(128, 14, 0.85); band(196, 36, 0.6); band(292, 8, 0.75); band(326, 56, 0.45)
}

// Diamonds on a dense lattice: the halftone in the reference's button.
func diamonds(_ c: CGContext) {
  c.setFillColor(white(1))
  let step: CGFloat = 32, r: CGFloat = 11
  for (ox, oy) in [(CGFloat(16), CGFloat(16)), (CGFloat(48), CGFloat(48))] {
    var y = oy - 2 * step
    while y < CGFloat(N) + 2 * step {
      var x = ox - 2 * step
      while x < CGFloat(N) + 2 * step {
        c.beginPath(); c.move(to: CGPoint(x: x - r, y: y)); c.addLine(to: CGPoint(x: x, y: y + r))
        c.addLine(to: CGPoint(x: x + r, y: y)); c.addLine(to: CGPoint(x: x, y: y - r)); c.closePath(); c.fillPath()
        x += 2 * step
      }
      y += 2 * step
    }
  }
}

// A gear: square teeth round a disc, a hole through the middle.
func gear(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ turn: CGFloat, teeth: Int = 8) {
  c.saveGState(); c.translateBy(x: cx, y: cy); c.rotate(by: turn)
  let p = CGMutablePath()
  let inner = r * 0.74, n = teeth * 4
  for i in 0..<n {
    let a = CGFloat(i) / CGFloat(n) * 2 * .pi - .pi / CGFloat(n)
    let rr = (i % 4 < 2) ? r : inner
    let pt = CGPoint(x: cos(a) * rr, y: sin(a) * rr)
    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
  }
  p.closeSubpath()
  p.addEllipse(in: CGRect(x: -r * 0.34, y: -r * 0.34, width: r * 0.68, height: r * 0.68))
  c.addPath(p); c.setFillColor(white(1)); c.fillPath(using: .evenOdd)
  c.restoreGState()
}

// A cube seen from a corner, in one tone: the three faces are told apart by
// the clear lines between them.
func cube(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ turn: CGFloat) {
  c.saveGState(); c.translateBy(x: cx, y: cy); c.rotate(by: turn)
  var v: [CGPoint] = []
  for i in 0..<6 { let a = CGFloat(i) * .pi / 3 + .pi / 6; v.append(CGPoint(x: cos(a) * r, y: sin(a) * r)) }
  c.beginPath(); c.move(to: v[0]); for q in v.dropFirst() { c.addLine(to: q) }
  c.closePath(); c.setFillColor(white(1)); c.fillPath()
  c.setBlendMode(.clear); c.setLineWidth(max(3, r * 0.13)); c.setLineCap(.butt)
  for i in [0, 2, 4] { c.beginPath(); c.move(to: .zero); c.addLine(to: v[i]); c.strokePath() }
  c.restoreGState()
}

// Eight of a thing packed into a tile, each its own size and turn, none over
// an edge, so a title bar is full of them and cuts through the big ones.
typealias Mark = (CGContext, CGFloat, CGFloat, CGFloat, CGFloat) -> Void
func scatter(_ mark: @escaping Mark) -> (CGContext) -> Void {
  return { c in
    mark(c, 66, 190, 56, 0.26)
    mark(c, 186, 84, 43, -0.35)
    mark(c, 60, 62, 29, 0.6)
    mark(c, 190, 206, 33, -0.1)
    mark(c, 124, 128, 17, 0.9)
    mark(c, 128, 24, 15, 0.2)
    mark(c, 236, 150, 13, -0.6)
    mark(c, 14, 128, 13, 0.4)
  }
}

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
canvas(shine, out + "/shine.png", width: 512)
canvas(glow, out + "/glow.png", width: 128, height: 128)
canvas(diamonds, out + "/diamonds.png")
canvas(scatter { c, x, y, r, t in gear(c, x, y, r, t) }, out + "/gears.png")
canvas(scatter { c, x, y, r, t in cube(c, x, y, r, t) }, out + "/cubes.png")
print("wrote shine, glow, diamonds, gears, cubes to \(out)")
