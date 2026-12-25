import AppKit
import Foundation
let folder = URL(fileURLWithPath: "Sources/TriviaImages")
for (source, destination, limit) in [("02_000043_60KB.jpg","saturn.jpg",10000),("03_000061_60KB.jpg","river.jpg",15000)] {
    guard let original = NSImage(contentsOf: folder.appendingPathComponent(source)) else { fatalError(source) }
    var result: Data?
    for width in [800,720,640,560,480,400,320] {
        let height = max(1, Int(Double(width) * original.size.height / original.size.width))
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 3, hasAlpha: false, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { fatalError("bitmap") }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        original.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
        NSGraphicsContext.restoreGraphicsState()
        for q in stride(from: 0.9, through: 0.1, by: -0.025) {
            if let data = bitmap.representation(using: .jpeg, properties: [.compressionFactor: q]), data.count <= limit { result = data; break }
        }
        if result != nil { break }
    }
    guard let data = result else { fatalError("Cannot compress " + source) }
    try data.write(to: folder.appendingPathComponent(destination))
    print(destination, data.count)
}
