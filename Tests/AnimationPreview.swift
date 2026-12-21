import AppKit
import ImageIO
import UniformTypeIdentifiers

// Deliberately compiled into Verify only. All events below are synthetic.
enum AnimationPreview {
    static func write(to directory: URL) throws {
        let url = directory.appendingPathComponent("07-四位伙伴.gif")
        let frames = 96
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames, nil)
        else {
            throw StorageError(message: "无法创建动画预览")
        }
        CGImageDestinationSetProperties(
            dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for i in 0..<frames {
            try autoreleasepool {
                let keyframes: [[Int]] = [
                    [], [0], [40], [56, 40], [49], [-1], [], [], [], [], [], [], [], [], [], [],
                ]
                let states: [Mood] = [
                    .idle, .work, .work, .work, .work, .track, .read, .think, .fast, .burn, .fix, .win, .win, .rest,
                    .sleep, .paused,
                ]
                let time = Double(i) / 12
                let hits = keyframes[i / 6].map { Held(key: $0 == -1 ? .mouse : .get($0), down: Double(i / 6) / 2) }
                let w = 864
                let h = 204
                let p = Pixels(w, h)
                p.cg.interpolationQuality = .none
                p.rect(0, 0, w, h, 0x12121f)
                for (index, pet) in Pet.allCases.enumerated() {
                    let x = index * 216
                    p.box(x + 4, 4, 208, h - 8, 0x24203c, 9)
                    let pose = Pose(
                        pet: pet, gear: .plain, mood: states[i / 6], hits: hits, physical: i < 36, gaze: 2, time: time,
                        delighted: (24...27).contains(i))
                    p.cg.saveGState()
                    p.cg.translateBy(x: CGFloat(x + 12), y: 184)
                    p.cg.scaleBy(x: 1, y: -1)
                    p.cg.draw(pose.image(), in: CGRect(x: 0, y: 0, width: 192, height: 168))
                    p.cg.restoreGState()
                }
                if i == 2 || i == 25 {
                    let name = i == 2 ? "10-角色合影.png" : "11-结算动作.png"
                    try NSBitmapImageRep(cgImage: p.image).representation(using: .png, properties: [:])!.write(
                        to: directory.appendingPathComponent(name))
                }
                CGImageDestinationAddImage(
                    dest, p.image,
                    [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.08]] as CFDictionary)
            }
        }
        if !CGImageDestinationFinalize(dest) { throw StorageError(message: "无法保存动画预览") }
    }
}
