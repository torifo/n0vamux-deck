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
                    title: String(format: "N0va Wallpaper %02d", index + 1),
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
