// The thumbnail title's fill (owner, Dec 9: "a lot more colors (mesh
// gradient please inside the text)"): a real SwiftUI MeshGradient, as
// tools/mesh_gradients.swift makes the UI's, but bright and saturated for a
// thumbnail: gold, orange, hot pink, violet, blue, cyan and lime woven in a
// 5 x 3 grid with the interior points pushed off the grid.
//
//   swift tools/title_mesh.swift assets/marketing/title_mesh.png
import SwiftUI
import AppKit

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r/255, green: g/255, blue: b/255, opacity: 1) }

let w = 5, h = 3
var pts: [SIMD2<Float>] = []
for j in 0..<h { for i in 0..<w {
  var x = Float(i) / Float(w - 1), y = Float(j) / Float(h - 1)
  if i > 0 && i < w - 1 { x += 0.10 * sin(Float(i * 7 + j * 13) * 1.7) }
  if j > 0 && j < h - 1 { y += 0.16 * cos(Float(i * 11 + j * 5) * 2.3) }
  pts.append(SIMD2(x, y))
} }
let colors: [Color] = [
  rgb(255,226,40),  rgb(255,140,30), rgb(255,60,140), rgb(170,80,255), rgb(60,170,255),
  rgb(255,170,20),  rgb(255,80,90),  rgb(220,70,230), rgb(70,120,255), rgb(40,220,220),
  rgb(255,110,40),  rgb(255,200,30), rgb(140,230,60), rgb(40,210,150), rgb(120,110,255),
]
@MainActor func run() {
  let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "title_mesh.png"
  let view = MeshGradient(width: w, height: h, points: pts, colors: colors,
                          background: .black, smoothsColors: true, colorSpace: .perceptual)
    .frame(width: 2048, height: 768)
  let r = ImageRenderer(content: view); r.scale = 1
  let rep = NSBitmapImageRep(cgImage: r.cgImage!)
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
  print("wrote", out)
}
MainActor.assumeIsolated { run() }
