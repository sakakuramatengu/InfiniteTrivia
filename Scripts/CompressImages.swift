import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
let folder = URL(fileURLWithPath: "Sources/TriviaImages")
for (source, destination, limit) in [("02_000043_60KB.jpg","saturn.jpg",10000),("03_000061_60KB.jpg","river.jpg",15000)] {
    guard let input = CGImageSourceCreateWithURL(folder.appendingPathComponent(source) as CFURL, nil) else { fatalError(source) }
    var result: Data?
    for width in [800,720,640,560,480,400,320,240] {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: width, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary
        guard let image = CGImageSourceCreateThumbnailAtIndex(input, 0, options) else { continue }
        for q in stride(from: 0.9, through: 0.05, by: -0.025) {
            let buffer = NSMutableData()
            guard let output = CGImageDestinationCreateWithData(buffer as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil) else { continue }
            CGImageDestinationAddImage(output, image, [kCGImageDestinationLossyCompressionQuality: q] as CFDictionary)
            if CGImageDestinationFinalize(output), buffer.length <= limit { result = buffer as Data; break }
        }
        if result != nil { break }
    }
    guard let data = result else { fatalError("Cannot compress " + source) }
    try data.write(to: folder.appendingPathComponent(destination))
    print(destination, data.count)
}
