import AppKit

// Paints small marks out of a screenshot by diffusing the pixels around each one inward (a Laplace
// fill), so a smooth wallpaper closes over it. Used to take the Dots bar's dots out of the camera
// shots captured with Dots, now that Blob Camera has no bar.
// Usage: swift paint-out.swift <in.png> <out.png> <x,y,radius,top> ...
//   top: the card's top edge; nothing above it is used or changed (0 for none).
let args = CommandLine.arguments
let input = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
// Into a known 8-bit RGBX buffer, no alpha (what the store wants), rows from the top.
let width = input.width, height = input.height
let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                        space: input.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
context.draw(input, in: CGRect(x: 0, y: 0, width: width, height: height))
let data = context.data!.assumingMemoryBound(to: UInt8.self)

for spec in args.dropFirst(3) {
    let v = spec.split(separator: ",").map { Double($0)! }
    let cx = Int(v[0]), cy = Int(v[1]), radius = v[2], top = Int(v[3])
    let reach = Int(radius) + 2
    // Pixels to fill (image coordinates, y down), and every pixel we may read.
    var masked: [(Int, Int)] = []
    var isMasked = Set<Int>()
    for y in max(cy - reach, top + 1)...(cy + reach) {
        for x in (cx - reach)...(cx + reach) where hypot(Double(x - cx), Double(y - cy)) <= radius {
            masked.append((x, y))
            isMasked.insert(y * width + x)
        }
    }
    func readable(_ x: Int, _ y: Int) -> Bool { y > top && y < height && x >= 0 && x < width }
    var values = [Int: [Double]]()
    for (x, y) in masked { values[y * width + x] = [0, 0, 0] }
    func pixel(_ x: Int, _ y: Int) -> [Double] {
        if let value = values[y * width + x] { return value }
        let i = (y * width + x) * 4
        return [Double(data[i]), Double(data[i + 1]), Double(data[i + 2])]
    }
    // Start from the mean of the ring around it, then relax.
    var ring = [0.0, 0.0, 0.0], count = 0.0
    for y in (cy - reach - 2)...(cy + reach + 2) {
        for x in (cx - reach - 2)...(cx + reach + 2) where readable(x, y) && !isMasked.contains(y * width + x) {
            let d = hypot(Double(x - cx), Double(y - cy))
            if d > radius, d <= radius + 3 { let p = pixel(x, y); ring = zip(ring, p).map(+); count += 1 }
        }
    }
    for (x, y) in masked { values[y * width + x] = ring.map { $0 / count } }
    for _ in 0..<800 {
        for (x, y) in masked {
            var sum = [0.0, 0.0, 0.0], n = 0.0
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] where readable(x + dx, y + dy) {
                sum = zip(sum, pixel(x + dx, y + dy)).map(+); n += 1
            }
            values[y * width + x] = sum.map { $0 / n }
        }
    }
    for (x, y) in masked {
        let i = (y * width + x) * 4, p = values[y * width + x]!
        data[i] = UInt8(p[0].rounded()); data[i + 1] = UInt8(p[1].rounded()); data[i + 2] = UInt8(p[2].rounded())
    }
    // The card's anti-aliased top edge: rebuild those rows across the mark from either side, so the
    // edge runs straight through where it was.
    guard top > 0 else { continue }
    for y in (top - 4)...(top + 2) {
        let left = cx - reach - 1, right = cx + reach + 1
        for x in (left + 1)..<right {
            let t = Double(x - left) / Double(right - left)
            for c in 0..<3 {
                let a = Double(data[(y * width + left) * 4 + c]), b = Double(data[(y * width + right) * 4 + c])
                data[(y * width + x) * 4 + c] = UInt8((a + (b - a) * t).rounded())
            }
        }
    }
}
let out = NSBitmapImageRep(cgImage: context.makeImage()!)
try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
print("Wrote \(args[2])")
