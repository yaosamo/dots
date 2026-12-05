import AppKit

// Blob Camera's app icon: the light tile Dots had, with one glossy green blob (the camera dot's
// green, in the bubble's wobble from BlobOutline). `--person` adds a head and shoulders in it, as
// the bubble shows you (the alternative). Writes every size of the app icon set and the site's
// icon, or with `--preview <out.png>` only a 1024 px preview.
// Usage: swift marketing/icons/render-app-icon.swift <repo root> [--person] [--preview <out.png>]
let args = CommandLine.arguments
let root = URL(fileURLWithPath: args.count > 1 ? args[1] : ".")
let withPerson = args.contains("--person")
let previewPath = args.firstIndex(of: "--preview").map { args[$0 + 1] }
let canvas: CGFloat = 1024

/// The bubble's blob (see BlobCamera/Camera/BlobOutline.swift): a circle pulled in by slow waves.
func blob(center: CGPoint, radius: CGFloat, time: CGFloat, depth: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let samples = 256
    for index in 0..<samples {
        let angle = CGFloat(index) / CGFloat(samples) * 2 * .pi
        let wave = 0.5 * sin(2 * angle + 0.9 * time) + 0.3 * sin(3 * angle - 1.3 * time + 1)
            + 0.2 * sin(5 * angle + 1.7 * time + 2)
        let distance = radius * (1 - depth * (0.5 + 0.5 * wave))
        let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
        index == 0 ? path.move(to: point) : path.addLine(to: point)
    }
    path.closeSubpath()
    return path
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func gradient(_ colors: [CGColor], _ locations: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: locations)!
}

func drawIcon(in context: CGContext) {
    // The tile: macOS's icon grid (824 pt in a 1024 canvas), light, with a soft drop shadow.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: color(0x000000, 0.28))
    context.addPath(tilePath)
    context.setFillColor(color(0xF4F4F5))
    context.fillPath()
    context.restoreGState()
    context.saveGState()
    context.addPath(tilePath)
    context.clip()
    context.drawLinearGradient(gradient([color(0xFFFFFF), color(0xECECEE)], [0, 1]),
                               start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])
    context.restoreGState()

    // The blob, a little above center, with the dots' colored glow under it.
    let center = CGPoint(x: 512, y: 520)
    let shape = blob(center: center, radius: 300, time: 2.1, depth: 0.11)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -16), blur: 40, color: color(0x1FB24A, 0.45))
    context.addPath(shape)
    context.setFillColor(color(0x2FC456))
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(shape)
    context.clip()
    // Glossy green, lighter at the top, like the Dots icon's dots.
    context.drawLinearGradient(gradient([color(0x7BE38E), color(0x34C759), color(0x23A848)], [0, 0.55, 1]),
                               start: CGPoint(x: 0, y: center.y + 300), end: CGPoint(x: 0, y: center.y - 300),
                               options: [])
    // You, in the bubble: a head and shoulders, cut off by its bottom edge.
    if withPerson {
    let person = CGMutablePath()
    person.addEllipse(in: CGRect(x: center.x - 92, y: center.y - 20, width: 184, height: 196))
    person.addPath(CGPath(roundedRect: CGRect(x: center.x - 210, y: center.y - 420, width: 420, height: 360),
                          cornerWidth: 190, cornerHeight: 170, transform: nil))
    context.addPath(person)
    context.setFillColor(color(0xFFFFFF, 0.92))
    context.fillPath()
    }
    // A soft highlight across the top.
    context.drawRadialGradient(gradient([color(0xFFFFFF, 0.35), color(0xFFFFFF, 0)], [0, 1]),
                               startCenter: CGPoint(x: center.x - 70, y: center.y + 210), startRadius: 0,
                               endCenter: CGPoint(x: center.x - 70, y: center.y + 210), endRadius: 230, options: [])
    context.restoreGState()

    // A hairline edge, as the bubble has.
    context.addPath(shape)
    context.setStrokeColor(color(0x000000, 0.06))
    context.setLineWidth(3)
    context.strokePath()
}

func png(side: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let graphics = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = graphics
    let context = graphics.cgContext
    context.interpolationQuality = .high
    context.scaleBy(x: CGFloat(side) / canvas, y: CGFloat(side) / canvas)
    drawIcon(in: context)
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

if let previewPath {
    try! png(side: 1024).write(to: URL(fileURLWithPath: previewPath))
    print("Wrote \(previewPath)")
    exit(0)
}
let set = root.appendingPathComponent("BlobCamera/Assets.xcassets/AppIcon.appiconset")
for (name, side) in [("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
                     ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256),
                     ("icon_256x256@2x", 512), ("icon_512x512", 512), ("icon_512x512@2x", 1024)] {
    try! png(side: side).write(to: set.appendingPathComponent("\(name).png"))
}
let site = root.appendingPathComponent("site")
try! png(side: 512).write(to: site.appendingPathComponent("icon.png"))
try! png(side: 180).write(to: site.appendingPathComponent("apple-touch-icon.png"))
try! png(side: 64).write(to: site.appendingPathComponent("favicon.png"))
print("Wrote the app icon set and the site's icon, touch icon and favicon")
