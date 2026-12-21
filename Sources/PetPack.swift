import AppKit
import ImageIO
import UniformTypeIdentifiers

struct PetFileError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

enum PetTheme: String, Codable, CaseIterable {
    case lilac, apricot, indigo, mint
    var base: Pet {
        switch self {
        case .lilac: return .robot
        case .apricot: return .cat
        case .indigo: return .coder
        case .mint: return .slime
        }
    }
}

extension Mood {
    // Protocol keys stay stable even if display strings change.
    var animationKey: String {
        switch self {
        case .idle: return "idle"
        case .paused: return "paused"
        case .sleep: return "sleep"
        case .think: return "think"
        case .read: return "read"
        case .work: return "work"
        case .fast: return "fast"
        case .burn: return "burn"
        case .fix: return "fix"
        case .track: return "track"
        case .win: return "win"
        case .rest: return "rest"
        }
    }
}

// Frames are decoded once. The renderer uses the same canvas and input pipeline as built-in pets.
struct PetSkin: Identifiable {
    static let width = 54, height = 36
    let id: UUID
    let name: String
    let theme: PetTheme
    let fps: Int
    let states: [String: [Int]]
    let frames: [CGImage]
    let data: Data
    var key: String { "custom." + id.uuidString }
    var menuIcon: NSImage {
        NSImage(cgImage: frames[frameIndex(.idle, time: 0)], size: NSSize(width: 27, height: 18))
    }

    func frameIndex(_ mood: Mood, time: Double, gaze: Int = 0, delighted: Bool = false) -> Int {
        // Three gaze frames are driven by the mouse, never by a timed loop.
        if mood == .track, let eyes = states["track"], eyes.count == 3 {
            return eyes[gaze.signum() + 1]
        }
        guard let sequence = (delighted ? states["token"] : nil) ?? states[mood.animationKey],
            !sequence.isEmpty
        else { return 0 }
        return sequence[Int(max(0, time) * Double(fps)) % sequence.count]
    }
    func draw(_ p: Pixels, mood: Mood, time: Double, gaze: Int, delighted: Bool) {
        let image = frames[frameIndex(mood, time: time, gaze: gaze, delighted: delighted)]
        // Pixels has a top-left origin. Quartz image drawing expects bottom-left.
        p.cg.saveGState()
        p.cg.interpolationQuality = .none
        p.cg.translateBy(x: 5, y: CGFloat(Self.height))
        p.cg.scaleBy(x: 1, y: -1)
        p.cg.draw(image, in: CGRect(x: 0, y: 0, width: Self.width, height: Self.height))
        p.cg.restoreGState()
    }
}

enum PetPack {
    static let maxBytes = 1024 * 1024
    private struct Manifest: Decodable {
        let format: String
        let version: Int
        let id: UUID
        let name: String
        let theme: PetTheme
        let fps: Int
        let states: [String: [Int]]
        let png: Data
    }

    static func read(_ url: URL) throws -> PetSkin {
        guard url.isFileURL, url.pathExtension.lowercased() == "megpet" else {
            throw PetFileError("请选择 .megpet 桌宠包。")
        }
        let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true else {
            throw PetFileError("请选择桌宠包文件，不支持文件夹或链接。")
        }
        guard let size = info.fileSize, (1...maxBytes).contains(size) else {
            throw PetFileError("桌宠包为空或超过 1 MB。")
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        guard let data = try file.read(upToCount: maxBytes + 1), data.count == size else {
            throw PetFileError("读取不完整，请重新选择桌宠包。")
        }
        return try decode(data)
    }

    static func decode(_ data: Data) throws -> PetSkin {
        guard data.count <= maxBytes, let m = try? JSONDecoder().decode(Manifest.self, from: data) else {
            throw PetFileError("桌宠包损坏或清单不完整，请使用符合协议的 .megpet 文件。")
        }
        guard m.format == "megpt.pet", m.version == 1 else {
            throw PetFileError("暂时只支持 MeGPT 桌宠协议 v1。")
        }
        let name = m.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...20).contains(name.count), name.utf8.count <= 120,
            name.rangeOfCharacter(from: .controlCharacters.union(.newlines)) == nil,
            Pet(rawValue: name) == nil
        else {
            throw PetFileError("名字应为 1 至 20 个字符，不能使用内置角色名或换行符。")
        }
        let required = Set(Mood.allCases.map(\.animationKey))
        let keys = Set(m.states.keys)
        guard required.isSubset(of: keys), keys.isSubset(of: required.union(["token"])) else {
            throw PetFileError("请提供全部 12 种标准动作。可选的结算表情名为 token。")
        }
        guard (1...12).contains(m.fps) else { throw PetFileError("帧率应为每秒 1 至 12 帧。") }
        guard m.states["track"]?.count == 3 else {
            throw PetFileError("追踪动作 track 需要按向左、居中、向右的顺序提供三个帧编号。")
        }
        let frames = try decodeFrames(m.png)
        for (key, sequence) in m.states {
            guard (1...120).contains(sequence.count), sequence.allSatisfy(frames.indices.contains) else {
                throw PetFileError("动作 \(key) 应包含 1 至 120 个有效帧编号，编号从 0 开始。")
            }
        }
        let idle = Set(m.states["idle"] ?? [])
        guard idle.count > 1 else { throw PetFileError("待机动画应至少使用两幅不同画面。") }
        let idlePixels = Set(idle.compactMap { frames[$0].dataProvider?.data as Data? })
        guard idlePixels.count > 1 else { throw PetFileError("待机动画需要有可见变化。") }
        return PetSkin(id: m.id, name: name, theme: m.theme, fps: m.fps, states: m.states, frames: frames, data: data)
    }

    private static func decodeFrames(_ png: Data) throws -> [CGImage] {
        guard let src = CGImageSourceCreateWithData(png as CFData, nil),
            CGImageSourceGetType(src) as String? == UTType.png.identifier,
            CGImageSourceGetCount(src) == 1,
            let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
            let w = props[kCGImagePropertyPixelWidth] as? Int,
            let h = props[kCGImagePropertyPixelHeight] as? Int,
            (1...2592).contains(w), (1...1728).contains(h)
        else {
            throw PetFileError("桌宠包中需要一张有效的静态 PNG 图集。")
        }
        let width = PetSkin.width
        let height = PetSkin.height
        let cols = w / width
        let count = cols * (h / height)
        guard w % width == 0, h % height == 0, (2...48).contains(count) else {
            throw PetFileError("图集每格应为 54 × 36 像素，共 2 至 48 格。")
        }
        guard
            let sheet = CGImageSourceCreateImageAtIndex(
                src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
            CGImageSourceGetStatusAtIndex(src, 0) == .statusComplete
        else {
            throw PetFileError("PNG 图集解码失败。")
        }
        return try (0..<count).map { index in
            let rect = CGRect(x: index % cols * width, y: index / cols * height, width: width, height: height)
            guard let crop = sheet.cropping(to: rect) else { throw PetFileError("图集无法分帧。") }
            // Normalize to 8-bit premultiplied RGBA and detach the frame from the source image.
            let cell = Pixels(width, height)
            cell.cg.translateBy(x: 0, y: CGFloat(height))
            cell.cg.scaleBy(x: 1, y: -1)
            cell.cg.interpolationQuality = .none
            cell.cg.draw(crop, in: CGRect(x: 0, y: 0, width: width, height: height))
            let pixels = cell.cg.data!.assumingMemoryBound(to: UInt8.self)
            let indices = 0..<(width * height)
            guard indices.contains(where: { pixels[$0 * 4 + 3] >= 128 }),
                indices.contains(where: { pixels[$0 * 4 + 3] == 0 })
            else {
                throw PetFileError("第 \(index) 号画面缺少可见角色或透明背景。")
            }
            return cell.image
        }
    }
}

// Received file names never become paths. Only a validated UUID determines the local copy.
struct PetLibrary {
    static let limit = 10
    let folder: URL?
    private(set) var pets: [PetSkin] = []
    private var pendingFiles: ArraySlice<URL> = []
    var isFull: Bool { pets.count >= Self.limit }

    init(folder: URL?, selectedKey: String? = nil) {
        self.folder = folder
        guard let folder,
            let urls = try? FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        else { return }
        // Load the active pack first if upgrading from an uncapped library.
        var files = urls.filter { $0.pathExtension == "megpet" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
        if files.count > Self.limit, let selectedKey,
            let index = files.firstIndex(where: {
                "custom." + $0.deletingPathExtension().lastPathComponent == selectedKey
            })
        {
            let selected = files.remove(at: index)
            files.insert(selected, at: 0)
        }
        pendingFiles = files[...]
        fillAvailableSlots()
    }

    private mutating func fillAvailableSlots() {
        while !isFull, let file = pendingFiles.popFirst() {
            guard let pet = try? PetPack.read(file),
                file.lastPathComponent == Self.filename(pet.id)
            else { continue }
            pets.append(pet)
        }
        sort()
    }

    private static func filename(_ id: UUID) -> String { id.uuidString + ".megpet" }
    private mutating func sort() {
        pets.sort {
            let order = $0.name.localizedStandardCompare($1.name)
            return order == .orderedSame ? $0.key < $1.key : order == .orderedAscending
        }
    }
    func validateImport(_ incoming: [PetSkin]) throws {
        let ids = Set(incoming.map(\.id))
        guard ids.count == incoming.count else {
            throw PetFileError("所选文件包含同一桌宠的多个版本，请为每个造型选择一个文件。")
        }
        guard ids.union(pets.map(\.id)).count <= Self.limit else {
            throw PetFileError("最多可添加 \(Self.limit) 个自定义桌宠，当前还可添加 \(Self.limit - pets.count) 个。请减少选择或先移除已有造型。")
        }
    }

    mutating func install(_ pet: PetSkin) throws {
        try validateImport([pet])
        if let folder {
            try FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            try pet.data.write(to: folder.appendingPathComponent(Self.filename(pet.id)), options: .atomic)
        }
        pets.removeAll { $0.id == pet.id }
        pets.append(pet)
        sort()
    }
    mutating func remove(_ id: UUID) throws {
        guard pets.contains(where: { $0.id == id }) else { return }
        if let folder {
            let file = folder.appendingPathComponent(Self.filename(id))
            if FileManager.default.fileExists(atPath: file.path) {
                guard try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
                    throw PetFileError("本地副本已被替换，无法移除。")
                }
                try FileManager.default.removeItem(at: file)
            }
        }
        pets.removeAll { $0.id == id }
        if !pendingFiles.isEmpty { fillAvailableSlots() }
    }
}
