// Real mesh gradients for the game (owner, Nov 26: "most gradients should be
// mesh gradients from either free images or made using online tools. NO FAKE
// MESH GRADIENTS WITH CIRCLES. ONLY REAL MESH GRADIENTS").
//
// Every image here is drawn by SwiftUI's MeshGradient: a grid of colour
// points joined by smooth Bezier patches (the same construction as an
// Illustrator gradient mesh or an SVG 2 meshgradient), not soft circles
// stacked on each other. Run on a Mac:
//
//   swift tools/mesh_gradients.swift <out-dir>
//
// It writes the UI set (ui_<name>.png, 512 px), the world ground
// (ground.png, 1024 px over the 2048-stud field) and ground64.txt: the same
// ground mesh drawn at 64 x 64 as base64 RGB, which DigCube.GROUND_MESH holds
// so the server and every client colour the rock exactly like the ground
// texture (src/DigCube.lua, D.groundAt).
import SwiftUI
import AppKit

struct Mesh {
  let w: Int, h: Int
  let points: [SIMD2<Float>]
  let colors: [Color]
}

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r/255, green: g/255, blue: b/255, opacity: 1) }

// A deterministic wobble so interior points sit off the grid (organic
// patches); edge points stay on the edge so the mesh covers the square.
func jitter(_ i: Int, _ j: Int, _ w: Int, _ h: Int, _ amount: Float, _ seed: Int) -> SIMD2<Float> {
  var x = Float(i) / Float(w - 1), y = Float(j) / Float(h - 1)
  if i > 0 && i < w - 1 { x += amount * sin(Float(i * 7 + j * 13 + seed) * 1.7) / Float(w - 1) }
  if j > 0 && j < h - 1 { y += amount * cos(Float(i * 11 + j * 5 + seed) * 2.3) / Float(h - 1) }
  return SIMD2(x, y)
}

@MainActor func write(_ mesh: Mesh, _ size: Int, _ path: String) -> NSBitmapImageRep {
  let view = MeshGradient(width: mesh.w, height: mesh.h, points: mesh.points, colors: mesh.colors,
                          background: .black, smoothsColors: true, colorSpace: .perceptual)
    .frame(width: CGFloat(size), height: CGFloat(size))
  let r = ImageRenderer(content: view); r.scale = 1
  let rep = NSBitmapImageRep(cgImage: r.cgImage!)
  if !path.isEmpty { try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)) }
  return rep
}

// UI palettes: w x h colours, row by row (top row first).
func ui(_ seed: Int, _ w: Int, _ h: Int, _ cs: [Color], wobble: Float = 0.32) -> Mesh {
  var pts: [SIMD2<Float>] = []
  for j in 0..<h { for i in 0..<w { pts.append(jitter(i, j, w, h, wobble, seed)) } }
  return Mesh(w: w, h: h, points: pts, colors: cs)
}

let UI: [(String, Mesh)] = [
  // Light panels (the HUD card, the shop, plates): cream, peach, blush, lilac, butter.
  ("paper", ui(3, 4, 4, [
    rgb(252,246,238), rgb(255,232,212), rgb(250,220,226), rgb(238,228,248),
    rgb(255,240,214), rgb(252,244,236), rgb(246,232,240), rgb(230,226,248),
    rgb(232,244,234), rgb(255,236,222), rgb(253,247,240), rgb(250,226,214),
    rgb(240,232,250), rgb(226,240,236), rgb(255,238,206), rgb(248,236,230)])),
  // Dark panels (toolbar, prompts, chips): plum, indigo, wine, deep teal, ember.
  ("dusk", ui(5, 4, 4, [
    rgb(62,46,82), rgb(48,52,96), rgb(84,50,88), rgb(44,60,92),
    rgb(92,52,72), rgb(58,48,86), rgb(40,64,90), rgb(70,44,78),
    rgb(38,70,86), rgb(76,56,96), rgb(100,60,64), rgb(52,46,84),
    rgb(56,50,92), rgb(96,58,70), rgb(48,72,96), rgb(66,46,74)])),
  // The ore rainbow (loading screen, bag, rich moments): the ground's hues, pastel.
  ("ore", ui(9, 4, 4, [
    rgb(255,158,176), rgb(255,196,140), rgb(250,228,146), rgb(166,226,184),
    rgb(214,166,232), rgb(255,176,160), rgb(255,214,150), rgb(150,214,232),
    rgb(176,172,244), rgb(236,160,214), rgb(180,230,200), rgb(146,196,244),
    rgb(150,200,240), rgb(170,170,244), rgb(220,160,230), rgb(255,170,186)])),
  // Ready / buy: mint, aqua, lime cream, sea.
  ("mint", ui(13, 3, 3, [
    rgb(150,226,190), rgb(196,240,200), rgb(130,210,220),
    rgb(120,200,176), rgb(170,232,206), rgb(214,240,174),
    rgb(110,190,186), rgb(146,222,214), rgb(160,226,180)])),
  // Cash: gold, apricot, honey, coral.
  ("gold", ui(17, 3, 3, [
    rgb(255,214,104), rgb(255,184,110), rgb(255,226,150),
    rgb(255,170,118), rgb(255,204,96), rgb(250,226,140),
    rgb(255,196,92), rgb(255,156,124), rgb(255,218,120)])),
  // Weather and night: teal, violet, deep blue, green, magenta.
  ("aurora", ui(21, 4, 3, [
    rgb(40,58,120), rgb(70,170,160), rgb(110,84,196), rgb(36,48,104),
    rgb(84,206,150), rgb(56,72,150), rgb(170,82,170), rgb(64,190,180),
    rgb(30,44,96), rgb(120,90,200), rgb(60,140,170), rgb(44,52,110)])),
  // Full / close / careful: coral, rose, peach, plum.
  ("ember", ui(25, 3, 3, [
    rgb(255,128,112), rgb(255,170,140), rgb(240,96,120),
    rgb(232,90,110), rgb(255,140,118), rgb(200,80,120),
    rgb(255,160,130), rgb(220,96,128), rgb(255,120,104)])),
]

// The ground: 10 x 10 colour points over the 2048-stud field (x across, z
// down the image). An even grid puts no point on the hub itself: the four
// nearest sit about 160 studs out, right on the ring of plots, each its own
// saturated pastel, so the ground by the hub already has colour (a single
// cream point there blended toward its opposite hues and read white under
// the day haze, seen in Play on Nov 26). Each ring out is deeper (darker and
// richer): deep colour is tough ground that pays more. The hue turns around
// the hub with a twist: red for Ruby, orange for Amber, blue for Quartz,
// purple for Violet, with yellow, green and pink plain ground between.
func hsl(_ h: Double, _ s: Double, _ l: Double) -> (Double, Double, Double) {
  let c = (1 - abs(2 * l - 1)) * s
  let hp = (h.truncatingRemainder(dividingBy: 1) + 1).truncatingRemainder(dividingBy: 1) * 6
  let x = c * (1 - abs(hp.truncatingRemainder(dividingBy: 2) - 1))
  var r = 0.0, g = 0.0, b = 0.0
  switch Int(hp) { case 0: (r,g,b)=(c,x,0); case 1: (r,g,b)=(x,c,0); case 2: (r,g,b)=(0,c,x)
  case 3: (r,g,b)=(0,x,c); case 4: (r,g,b)=(x,0,c); default: (r,g,b)=(c,0,x) }
  let m = l - c / 2
  return ((r + m) * 255, (g + m) * 255, (b + m) * 255)
}
func groundMesh() -> Mesh {
  let n = 10
  var pts: [SIMD2<Float>] = [], cs: [Color] = []
  // (lightness, saturation) per ring, the hub's ring first.
  let rings: [(Double, Double)] = [(0.76, 0.86), (0.70, 0.80), (0.63, 0.76), (0.57, 0.72), (0.52, 0.70)]
  for j in 0..<n {
    for i in 0..<n {
      pts.append(jitter(i, j, n, n, 0.30, 41))
      let dx = Double(i) - 4.5, dz = Double(j) - 4.5
      let ring = Int(max(abs(dx), abs(dz)) - 0.5)
      let hue = atan2(dz, dx) / (2 * .pi) + Double(ring) * 0.06 + 0.02
      let (l, sat) = rings[ring]
      var c = hsl(hue, sat, l)
      // A little warm stone in every colour keeps it ground, not neon.
      c = (c.0 * 0.93 + 214 * 0.07, c.1 * 0.93 + 206 * 0.07, c.2 * 0.93 + 200 * 0.07)
      cs.append(rgb(c.0, c.1, c.2))
    }
  }
  return Mesh(w: n, h: n, points: pts, colors: cs)
}

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
MainActor.assumeIsolated {
  for (name, mesh) in UI { _ = write(mesh, 512, "\(out)/ui_\(name).png") }
  let ground = groundMesh()
  _ = write(ground, 1024, "\(out)/ground.png")
  let small = write(ground, 64, "")
  var bytes = [UInt8]()
  for y in 0..<64 { for x in 0..<64 {
    let c = small.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!
    bytes += [UInt8(max(0, min(255, (c.redComponent * 255).rounded()))),
              UInt8(max(0, min(255, (c.greenComponent * 255).rounded()))),
              UInt8(max(0, min(255, (c.blueComponent * 255).rounded())))]
  } }
  try! Data(bytes).base64EncodedString().write(toFile: "\(out)/ground64.txt", atomically: true, encoding: .utf8)
  print("wrote \(UI.count) UI meshes, ground.png and ground64.txt to \(out)")
}
