import Foundation

struct RemoteWallpaperItem: Equatable, Sendable {
    let id: String
    let title: String
    let dataName: String
    let chunkCount: Int
}

enum RemoteWallpaperError: Error {
    case invalidMapping
    case invalidResponse
}

final class RemoteWallpaperSource: Sendable {
    private let baseURL = URL(string: "https://yoshidan.github.io/savedata/")!
    private let session: URLSession
    private let titlesByID: [String: String] = [
        "1641358824371_647": "01 Hu Tao - Ghostlight",
        "1641358445915_88": "02 Eula - Tavern Counter",
        "1641358592619_256": "03 Klee - Reading Room",
        "1641358960412_21": "04 Hu Tao - Spirit Walk",
        "1641359023147_78": "05 Hu Tao - Boo Tao",
        "1641359344912_637": "06 Kazuha & Beidou - Harbor",
        "1641359467217_339": "07 Kazuha - Maple Duel",
        "1641359631827_905": "08 Kokomi & Gorou - Strategy Room",
        "1641359743572_881": "09 Kokomi - Ocean Palace",
        "1641359852821_563": "10 Zhongli - Quiet Study",
        "1641359950893_350": "11 Childe, Xiangling & Zhongli - Meal Prep",
        "1641363916955_657": "12 Ganyu - Lantern Harbor",
        "1641362482608_358": "13 Kokomi - Lantern Harbor Night",
        "1642584550546_329": "14 Zhongli - Stone Forest",
        "1643340825146_924": "15 Hu Tao - Mountain Path",
        "1642584842030_313": "16 Klee - Library",
        "1646304397948_842": "17 Keqing - Lantern Rite",
        "1647342225764_10": "18 Genshin Cast - Celebration",
        "1647342617247_516": "19 Genshin Orchestra - Stage",
        "1647343495012_936": "20 Raiden Shogun - Tea Break",
        "1641360134894_714": "21 HoYoverse Cast - Moonlit Hall",
        "1641360568077_889": "22 Summer Pool - Sunset"
    ]

    init(session: URLSession = .shared) {
        self.session = session
    }

    func catalog() async throws -> [RemoteWallpaperItem] {
        let mappingURL = baseURL.appendingPathComponent("mapping_v2.txt")
        let (data, response) = try await session.data(from: mappingURL)
        try validate(response: response)

        guard let text = String(data: data, encoding: .utf8) else {
            throw RemoteWallpaperError.invalidMapping
        }

        return text
            .split(whereSeparator: \.isNewline)
            .enumerated()
            .compactMap { index, line in
                let parts = line.split(separator: "=").map(String.init)
                guard parts.count >= 2 else {
                    return nil
                }

                let key = parts[0]
                let dataName = parts[1]
                let chunkCount = parts.count >= 3 ? Int(parts[2]) ?? 0 : 0
                return RemoteWallpaperItem(
                    id: key,
                    title: titlesByID[key] ?? String(format: "%02d N0va Desktop - %@", index + 1, key),
                    dataName: dataName,
                    chunkCount: chunkCount
                )
            }
    }

    func download(_ item: RemoteWallpaperItem, to directory: URL) async throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let destinationURL = directory.appendingPathComponent("\(item.title).mp4")
        let temporaryURL = destinationURL.appendingPathExtension("download")

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            return destinationURL
        }

        if FileManager.default.fileExists(atPath: temporaryURL.path) {
            try FileManager.default.removeItem(at: temporaryURL)
        }

        FileManager.default.createFile(atPath: temporaryURL.path, contents: nil)
        let output = try FileHandle(forWritingTo: temporaryURL)

        do {
            if item.chunkCount > 0 {
                for index in 1...item.chunkCount {
                    let chunkURL = baseURL.appendingPathComponent("game/\(item.dataName).ndf_chunk\(index)")
                    let data = try await downloadData(from: chunkURL)
                    try output.write(contentsOf: index == 1 ? data.dropFirst(2) : data)
                }
            } else {
                let url = baseURL.appendingPathComponent("game/\(item.dataName).ndf")
                let data = try await downloadData(from: url)
                try output.write(contentsOf: data.dropFirst(2))
            }

            try output.close()
            try FileManager.default.moveItem(at: temporaryURL, to: destinationURL)
            return destinationURL
        } catch {
            try? output.close()
            try? FileManager.default.removeItem(at: temporaryURL)
            throw error
        }
    }

    private func downloadData(from url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        try validate(response: response)
        return data
    }

    private func validate(response: URLResponse) throws {
        guard
            let response = response as? HTTPURLResponse,
            (200..<300).contains(response.statusCode)
        else {
            throw RemoteWallpaperError.invalidResponse
        }
    }
}
