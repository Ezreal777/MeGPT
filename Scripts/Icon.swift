import AppKit

@main
struct MakeIcon {
    static func main() throws {
        let source = Pose.icon()
        let dir = URL(fileURLWithPath: CommandLine.arguments[1])
        var chunks = Data()
        func block(_ code: String, _ bytes: Data) -> Data {
            var count = UInt32(bytes.count + 8).bigEndian
            return Data(code.utf8) + Data(bytes: &count, count: 4) + bytes
        }
        let tags = [
            16: ["icp4", "ic11"], 32: ["icp5", "ic12"], 128: ["ic07", "ic13"], 256: ["ic08", "ic14"],
            512: ["ic09", "ic10"],
        ]
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let n = size * scale
                let ctx = CGContext(
                    data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                ctx.interpolationQuality = .none
                ctx.draw(source, in: CGRect(x: 0, y: 0, width: n, height: n))
                let data = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
                chunks.append(block(tags[size]![scale - 1], data))
                try data.write(to: dir.appendingPathComponent("icon_\(size)x\(size)\(scale==2 ? "@2x" : "").png"))
            }
        }
        try block("icns", chunks).write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
    }
}
