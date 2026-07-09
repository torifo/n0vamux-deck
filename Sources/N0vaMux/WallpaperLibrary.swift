import AppKit
import Foundation

struct WallpaperItem: Equatable {
    let title: String
    let url: URL
}

@MainActor
final class WallpaperLibrary {
    private let fileManager: FileManager
    let primaryDirectory: URL
    private let directories: [URL]
    private let supportedExtensions = Set(["mp4", "mov", "m4v"])

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager

        let moviesDirectory = fileManager.urls(for: .moviesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Movies", isDirectory: true)
        let appSupportDirectory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)

        primaryDirectory = moviesDirectory.appendingPathComponent("N0vaMux Deck", isDirectory: true)
        directories = [
            primaryDirectory,
            appSupportDirectory.appendingPathComponent("N0vaMux Deck/Wallpapers", isDirectory: true)
        ]

        ensureDirectoriesExist()
        migrateLegacyOfficialDownloads()
    }

    func items() -> [WallpaperItem] {
        directories
            .flatMap(videoFiles(in:))
            .uniqued()
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            .map { url in
                WallpaperItem(title: url.deletingPathExtension().lastPathComponent, url: url)
            }
    }

    func importVideos(from urls: [URL]) throws -> [WallpaperItem] {
        ensureDirectoriesExist()

        for sourceURL in urls where supportedExtensions.contains(sourceURL.pathExtension.lowercased()) {
            let destinationURL = uniqueDestinationURL(for: sourceURL.lastPathComponent)
            if sourceURL.standardizedFileURL != destinationURL.standardizedFileURL {
                if fileManager.fileExists(atPath: destinationURL.path) {
                    try fileManager.removeItem(at: destinationURL)
                }
                try fileManager.copyItem(at: sourceURL, to: destinationURL)
            }
        }

        return items()
    }

    // Official downloads live in a subdirectory so they don't double-list
    // as "Local Videos" (items() only scans the top level of each directory).
    func remoteDownloadDirectory() -> URL {
        let directory = primaryDirectory.appendingPathComponent("Official", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    func openPrimaryDirectory() {
        ensureDirectoriesExist()
        NSWorkspace.shared.open(primaryDirectory)
    }

    private func ensureDirectoriesExist() {
        for directory in directories {
            try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
    }

    private func migrateLegacyOfficialDownloads() {
        let officialDirectory = remoteDownloadDirectory()
        guard
            let files = try? fileManager.contentsOfDirectory(
                at: primaryDirectory,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            )
        else {
            return
        }

        for file in files where supportedExtensions.contains(file.pathExtension.lowercased()) {
            guard isLegacyOfficialDownload(file) else {
                continue
            }

            let destination = uniqueDestinationURL(for: file.lastPathComponent, in: officialDirectory)
            try? fileManager.moveItem(at: file, to: destination)
        }
    }

    private func isLegacyOfficialDownload(_ url: URL) -> Bool {
        let name = url.deletingPathExtension().lastPathComponent
        if name.hasPrefix("CN game - ")
            || name.hasPrefix("CN lumi - ")
            || name.hasPrefix("CN defaultGroup - ")
            || name.hasPrefix("CN hkrpg - ")
            || name.hasPrefix("CN zzz - ") {
            return true
        }

        let pattern = #"^N0va Wallpaper [0-9]+$"#
        return name.range(of: pattern, options: .regularExpression) != nil
    }

    private func videoFiles(in directory: URL) -> [URL] {
        guard
            let files = try? fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            )
        else {
            return []
        }

        return files.filter { url in
            supportedExtensions.contains(url.pathExtension.lowercased())
        }
    }

    private func uniqueDestinationURL(for fileName: String) -> URL {
        uniqueDestinationURL(for: fileName, in: primaryDirectory)
    }

    private func uniqueDestinationURL(for fileName: String, in directory: URL) -> URL {
        let baseURL = directory.appendingPathComponent(fileName)
        guard fileManager.fileExists(atPath: baseURL.path) else {
            return baseURL
        }

        let baseName = baseURL.deletingPathExtension().lastPathComponent
        let fileExtension = baseURL.pathExtension

        for index in 2...999 {
            let candidateName = "\(baseName) \(index).\(fileExtension)"
            let candidateURL = directory.appendingPathComponent(candidateName)
            if !fileManager.fileExists(atPath: candidateURL.path) {
                return candidateURL
            }
        }

        return directory.appendingPathComponent("\(baseName) \(UUID().uuidString).\(fileExtension)")
    }
}

private extension Array where Element == URL {
    func uniqued() -> [URL] {
        var seen = Set<String>()
        return filter { url in
            seen.insert(url.standardizedFileURL.path).inserted
        }
    }
}
