// Turns Resources/AppIconSource.png (full-bleed square artwork) into a 1024×1024
// macOS icon: fits it to Apple's icon grid (824 pt rounded square, centred) and
// makes everything outside the rounded square transparent.
// Usage: swift scripts/make-icon.swift <source.png> <output-1024.png>
import AppKit

let args = CommandLine.arguments
guard args.count == 3,
      let source = NSImage(contentsOfFile: args[1]),
      let image = source.cgImage(forProposedRect: nil, context: nil, hints: nil)
else { fatalError("usage: make-icon <source.png> <output.png>") }

let canvas = 1024.0, shape = 824.0, inset = (canvas - shape) / 2
let out = CGContext(data: nil, width: Int(canvas), height: Int(canvas), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
out.interpolationQuality = .high
let rect = CGRect(x: inset, y: inset, width: shape, height: shape)
let radius = shape * 0.225
out.addPath(NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).cgPath)
out.clip()
out.draw(image, in: rect)

let rep = NSBitmapImageRep(cgImage: out.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
print("wrote", args[2])
