import AppKit

// Blob Camera's app icon from a finished square artwork (marketing/icons/app-icon-art.png): finds
// its rounded tile on the dark backdrop, crops just inside the tile's edge, and puts it on macOS's
// icon grid (an 824 pt tile with Apple's corner and a soft drop shadow, in a 1024 canvas). Writes
// the app icon set and the site's icons.
//
//   swift marketing/icons/frame-app-icon.swift [--preview out.png]

let args = CommandLine.arguments
let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
let artURL = root.appendingPathComponent("marketing/icons/app-icon-art.png")
guard let source = NSImage(contentsOf: artURL),
      let art = source.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("no art at \(artURL.path)") }

/// The art's tile: the bounding box of pixels clearly brighter than the black backdrop.
func tileBounds(_ image: CGImage) -> CGRect {
    let w = image.width, h = image.height
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    var minX = w, minY = h, maxX = 0, maxY = 0
    for y in 0..<h {
        for x in 0..<w {
            let i = (y * w + x) * 4
            if Int(pixels[i]) + Int(pixels[i + 1]) + Int(pixels[i + 2]) > 120 {
                minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
            }
        }
    }
    return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
}

// Crop a little inside the tile so its dark anti-aliased rim doesn't show under the new corner.
let bounds = tileBounds(art).insetBy(dx: 8, dy: 8)
let side = min(bounds.width, bounds.height)
let crop = CGRect(x: bounds.midX - side / 2, y: bounds.midY - side / 2, width: side, height: side).integral
let tileArt = art.cropping(to: crop)!

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func png(side px: Int) -> Data {
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: color(0x000000, 0.28))
    ctx.addPath(tilePath)
    ctx.setFillColor(color(0x4B1FB8))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(tilePath)
    ctx.clip()
    ctx.draw(tileArt, in: tile)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    return rep.representation(using: .png, properties: [:])!
}

if let i = args.firstIndex(of: "--preview"), i + 1 < args.count {
    try! png(side: 1024).write(to: URL(fileURLWithPath: args[i + 1]))
    exit(0)
}

let set = root.appendingPathComponent("BlobCamera/Assets.xcassets/AppIcon.appiconset")
for (name, px) in [("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
                   ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256),
                   ("icon_256x256@2x", 512), ("icon_512x512", 512), ("icon_512x512@2x", 1024)] {
    try! png(side: px).write(to: set.appendingPathComponent("\(name).png"))
}
let site = root.appendingPathComponent("site")
try! png(side: 512).write(to: site.appendingPathComponent("icon.png"))
try! png(side: 180).write(to: site.appendingPathComponent("apple-touch-icon.png"))
try! png(side: 64).write(to: site.appendingPathComponent("favicon.png"))
print("wrote the app icon set and site icons")
