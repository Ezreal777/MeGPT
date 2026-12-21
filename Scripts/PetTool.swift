import Foundation

@main
enum PetTool {
    static func main() {
        do {
            let args = CommandLine.arguments
            guard args.count == 3 else {
                throw PetFileError("用法：pack-pet.sh <素材目录> <输出.megpet> 或 pack-pet.sh --check <文件.megpet>")
            }
            let output = URL(fileURLWithPath: args[2]).standardizedFileURL
            guard output.pathExtension.lowercased() == "megpet" else { throw PetFileError("文件后缀应为 .megpet。") }
            let skin: PetSkin
            if args[1] == "--check" {
                skin = try PetPack.read(output)
            } else {
                let dir = URL(fileURLWithPath: args[1], isDirectory: true)
                let json = try Data(contentsOf: dir.appendingPathComponent("pet.json"))
                let png = try Data(contentsOf: dir.appendingPathComponent("sprites.png"))
                guard var fields = try JSONSerialization.jsonObject(with: json) as? [String: Any] else {
                    throw PetFileError("pet.json 必须是 JSON 对象。")
                }
                fields["png"] = png.base64EncodedString()
                let data = try JSONSerialization.data(
                    withJSONObject: fields, options: [.sortedKeys, .withoutEscapingSlashes])
                skin = try PetPack.decode(data)
                try data.write(to: output, options: .atomic)
            }
            print("通过校验 · \(skin.name) · \(skin.frames.count) 格 · \(skin.fps) 帧/秒 · \(output.lastPathComponent)")
        } catch {
            fputs("桌宠包处理失败 · \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}
