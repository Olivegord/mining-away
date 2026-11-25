// Contact sheets from a Studio recording, for reviewing motion frame by frame
// without ffmpeg (macOS only: AVFoundation).
//
//   swiftc -O tools/video_sheet.swift -o /tmp/video_sheet
//   /tmp/video_sheet <video.mp4> <outPrefix> <start> <end> <fps> [cols=4] [tileWidth=560] [perSheet=12]
//
// Writes <outPrefix>_00.jpg, _01.jpg ...: a grid of frames, each stamped with
// its time. One full-size frame: cols 1, tileWidth 1100, perSheet 1.
// The video comes from the Studio connector's video_capture tool (start,
// act, stop; the stop result gives the .mp4 path).
import AVFoundation
import AppKit
let a = CommandLine.arguments
guard a.count >= 6 else { print("usage"); exit(2) }
let asset = AVURLAsset(url: URL(fileURLWithPath: a[1]))
let prefix = a[2]
let start = Double(a[3])!, end0 = Double(a[4])!, fps = Double(a[5])!
let cols = a.count > 6 ? Int(a[6])! : 4
let tileW = a.count > 7 ? CGFloat(Double(a[7])!) : 560
let per = a.count > 8 ? Int(a[8])! : 12
let dur = CMTimeGetSeconds(asset.duration)
let end = min(end0, dur)
print("duration \(dur)")
let gen = AVAssetImageGenerator(asset: asset)
gen.appliesPreferredTrackTransform = true
gen.requestedTimeToleranceBefore = CMTime(seconds: 0.02, preferredTimescale: 600)
gen.requestedTimeToleranceAfter = CMTime(seconds: 0.02, preferredTimescale: 600)
var times: [Double] = []
var t = start
while t <= end { times.append(t); t += 1.0 / fps }
var sheet = 0
var i = 0
while i < times.count {
    let chunk = Array(times[i..<min(i + per, times.count)])
    var images: [(CGImage, Double)] = []
    for tt in chunk {
        if let cg = try? gen.copyCGImage(at: CMTime(seconds: tt, preferredTimescale: 600), actualTime: nil) { images.append((cg, tt)) }
    }
    if images.isEmpty { break }
    let aspect = CGFloat(images[0].0.height) / CGFloat(images[0].0.width)
    let tileH = (tileW * aspect).rounded()
    let rows = Int(ceil(Double(images.count) / Double(cols)))
    let W = Int(tileW) * cols, H = Int(tileH) * rows
    let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    for (n, (cg, tt)) in images.enumerated() {
        let c = n % cols, r = n / cols
        let rect = CGRect(x: CGFloat(c) * tileW, y: CGFloat(H) - CGFloat(r + 1) * tileH, width: tileW, height: tileH)
        ctx.draw(cg, in: rect)
        let ns = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ns
        let label = String(format: "%.2fs", tt) as NSString
        label.draw(at: CGPoint(x: rect.minX + 6, y: rect.minY + 4), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 20), .foregroundColor: NSColor.yellow, .strokeColor: NSColor.black, .strokeWidth: -3])
        NSGraphicsContext.restoreGraphicsState()
    }
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    let data = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.72])!
    let path = String(format: "%@_%02d.jpg", prefix, sheet)
    try! data.write(to: URL(fileURLWithPath: path))
    print(path, images.count)
    sheet += 1; i += per
}
