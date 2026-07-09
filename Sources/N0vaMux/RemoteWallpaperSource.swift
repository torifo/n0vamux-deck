import AVFoundation
import Foundation
import ImageIO

struct RemoteWallpaperItem: Equatable, Sendable {
    let id: String
    let title: String
    let game: WallpaperGame
    let source: RemoteWallpaperItemSource
    var sizeBytes: Int? = nil
}

enum RemoteWallpaperItemSource: Equatable, Sendable {
    case legacyMirror(dataName: String, chunkCount: Int)
    case directVideo(URL)
    case officialNDF(URL)
    case webImage(URL)
    case webZip(URL)

    var url: URL? {
        switch self {
        case .legacyMirror:
            return nil
        case .directVideo(let url), .officialNDF(let url), .webImage(let url), .webZip(let url):
            return url
        }
    }
}

final class LockedBox<Value>: @unchecked Sendable {
    private var value: Value
    private let lock = NSLock()

    init(_ value: Value) {
        self.value = value
    }

    func withLock<R>(_ body: (inout Value) -> R) -> R {
        lock.lock()
        defer { lock.unlock() }
        return body(&value)
    }
}

enum RemoteWallpaperError: Error {
    case invalidMapping
    case invalidResponse
    case invalidCipherText
    case emptyOfficialPage
    case invalidVideo
}

final class RemoteWallpaperSource: Sendable {
    private let legacyBaseURL = URL(string: "https://yoshidan.github.io/savedata/")!
    private let officialBaseURL = URL(string: "https://api-takumi-static.mihoyo.com/cls/backyard/api/")!
    private let officialAppID = "5f17af398d20e6ddc9767e5a"
    private let officialAPIKey = "o+qx6DjrrHcTGz1p"
    private let session: URLSession
    private let titleLanguage: WallpaperTitleLanguage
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
    private let japaneseTitlesByLegacyID: [String: String] = [
        "1641358824371_647": "01 胡桃 - 鬼火",
        "1641358445915_88": "02 エウルア - 酒場のカウンター",
        "1641358592619_256": "03 クレー - 読書部屋",
        "1641358960412_21": "04 胡桃 - 霊の散歩",
        "1641359023147_78": "05 胡桃 - ブー桃",
        "1641359344912_637": "06 楓原万葉 & 北斗 - 港",
        "1641359467217_339": "07 楓原万葉 - 紅葉の一戦",
        "1641359631827_905": "08 珊瑚宮心海 & ゴロー - 作戦室",
        "1641359743572_881": "09 珊瑚宮心海 - 海の宮殿",
        "1641359852821_563": "10 鍾離 - 静かな書斎",
        "1641359950893_350": "11 タルタリヤ・香菱・鍾離 - 食事の支度",
        "1641363916955_657": "12 甘雨 - 璃月港の灯",
        "1641362482608_358": "13 珊瑚宮心海 - 夜の璃月港",
        "1642584550546_329": "14 鍾離 - 石林",
        "1643340825146_924": "15 胡桃 - 山道",
        "1642584842030_313": "16 クレー - 図書館",
        "1646304397948_842": "17 刻晴 - 海灯祭",
        "1647342225764_10": "18 原神キャスト - 祝祭",
        "1647342617247_516": "19 原神オーケストラ - ステージ",
        "1647343495012_936": "20 雷電将軍 - ティーブレイク",
        "1641360134894_714": "21 HoYoverseキャスト - 月明かりの広間",
        "1641360568077_889": "22 サマープール - 夕暮れ"
    ]

    // Confirmed official group keys (verified against the live API 2026-07).
    // Per-item game classification comes from tags/author, not the group, so
    // the group only provides a fallback default.
    private let officialGroups: [(key: String, game: WallpaperGame)] = [
        ("game", .other),
        ("defaultGroup", .other),
        ("lumi", .lumi)
    ]

    // Manual display-name overrides for official catalog items whose API
    // names are cryptic (vid/id fallbacks). Keyed by RemoteWallpaperItem.id.
    private let titleOverridesByID: [String: String] = [:]

    // The official catalog often ships English and Chinese names only. Keep a
    // curated English -> Japanese layer so Japanese mode can still be useful
    // without falling back to Chinese.
    private let japaneseTitlesByEnglishTitle: [String: String] = [
        "Evanescia": "エヴァネスシア",
        "Silver Wolf LV.999": "銀狼 LV.999",
        "So Laughed the Masses": "かくして衆生は笑った",
        "Phantasmoon New Game": "ファンタスムーン・ニューゲーム",
        "The Third Anniversary": "3周年",
        "New: Eridan Sunset": "新・エリダンの日暮れ",
        "Unraveled for Daybreak": "夜明けに捧ぐ暴走",
        "Ashveil": "アッシュヴェイル",
        "Champions Never Fall to the Past": "英雄は過去に倒れない",
        "Sparxie": "スパークシー",
        "Yao Guang": "爻光",
        "Planarcadia": "プラナーケディア",
        "No Aha at Full Moon": "満月に「愉悦」はなし",
        "Encore for an Old Dream": "旧夢のアンコール",
        "The Dahlia": "ダリア",
        "Memories are the Prelude to Dreams": "記憶は夢の序章",
        "To Be Fuel for the Night": "夜を灯す燃料に",
        "Cyrene": "キュレネ",
        "As We've Written": "私たちが記したように",
        "As Tomorrow Became Yesterday": "明日が昨日になったとき",
        "On the Precipice of the Abyss": "深淵の瀬戸際で",
        "Krampus Compliance Authority": "クランプス・コンプライアンス機関",
        "pre-research": "事前研究",
        "Dan Heng • Permansor Terrae": "丹恒・騰荒",
        "Evernight": "長夜月",
        "Back to Earth in Evernight": "長夜に大地へ帰る",
        "Memories of Dreams Bygone": "過ぎ去った夢の記憶",
        "Spook Shack": "怪談小屋",
        "Wintery Wishes": "冬の願い",
        "9th Anniversary": "9周年",
        "Love Elf❤": "ラブエルフ❤",
        "Before Their Deaths": "彼らの死の前に",
        "Floral Voyage Into the Unknown": "未知への花の旅",
        "Do Not Go Gentle Into That Good Night": "穏やかにその良き夜へ入るな",
        "Spring Missive": "春の便り",
        "For the Sun is Set to Die": "太陽は沈み、死にゆく",
        "Tales of Midsummer Dreams": "真夏の夢物語",
        "The Impending Crash of Waves": "押し寄せる波音",
        "A Day With Yunkui Summit": "雲岿山での一日",
        "Night of Dice-Twirling Musings": "サイコロが巡る夜の随想",
        "Night of Gentle Lamplight": "やさしい灯火の夜",
        "Breath of All-Cleansing Rain": "すべてを洗う雨の息吹",
        "Vibrant Harriers Aloft in Spring Breeze": "春風に舞う鮮やかなチュウヒ",
        "Masquerade of the Guilty": "罪人の円舞曲",
        "Roses and Muskets": "薔薇と銃士",
        "Lean, Mean, Cleaning Machine! (Lumine)": "凄腕お掃除マシン！（蛍）",
        "Lean, Mean, Cleaning Machine! (Aether)": "凄腕お掃除マシン！（空）",
        "Genshin Concert 2023": "原神コンサート2023",
        "Memories of Herbal Aromas": "薬草の香りの記憶",
        "Dream of Roving Stars-Nahida": "流星の夢-ナヒーダ",
        "Dream of Roving Stars-Raiden Shogun": "流星の夢-雷電将軍",
        "Dream of Roving Stars-Zhongli": "流星の夢-鍾離",
        "Dream of Roving Stars-Venti": "流星の夢-ウェンティ",
        "Dream of Roving Stars-Lumine": "流星の夢-蛍",
        "Dream of Roving Stars-Aether": "流星の夢-空",
        "The Realm of Reflection": "映影の世界",
        "Twirling Radiance Throughout the Seasons": "四季を巡る輝き",
        "Thoughts Like Wind and Dew": "風露のような思い",
        "A Scattered Rainbow Over Spring Dew": "春露に散る虹",
        "A Handful of Golden Dreams": "黄金の夢ひと握り",
        "All Senses Clear, All Existence Void(I)": "六根清浄、諸相空無（一）",
        "All Senses Clear, All Existence Void(II)": "六根清浄、諸相空無（二）",
        "Akasha Pulses, the Kalpa Flame Rises(I)": "虚空の鼓動、劫火高揚（一）",
        "Akasha Pulses, the Kalpa Flame Rises(II)": "虚空の鼓動、劫火高揚（二）",
        "Akasha Pulses, the Kalpa Flame Rises(III)": "虚空の鼓動、劫火高揚（三）",
        "Strolling Beneath a Moon Awaiting Spring": "春を待つ月下の散歩",
        "Lonesome Dream": "孤独な夢",
        "Silhouette of a Wandering Kitsune": "流浪の狐の影",
        "Plenilune Gaze": "満月の眼差し",
        "Genshin Impact 2nd Anniversary": "原神2周年",
        "Brilliance of Blooming Fireworks": "咲き誇る花火の輝き",
        "Hanamizaka's Aspirations": "花見坂の志",
        "Sigil of Permission": "百無禁忌籙"
    ]

    init(titleLanguage: WallpaperTitleLanguage = .english, session: URLSession = .shared) {
        self.titleLanguage = titleLanguage
        self.session = session
    }

    func catalog() async throws -> [RemoteWallpaperItem] {
        let optionalOfficialItems = try? await officialCatalog()
        let optionalLegacyItems = try? await legacyCatalog()
        let webItems = webCatalogItems()

        guard optionalOfficialItems != nil || optionalLegacyItems != nil || !webItems.isEmpty else {
            throw RemoteWallpaperError.invalidResponse
        }

        let officialItems = optionalOfficialItems ?? []
        let legacyItems = optionalLegacyItems ?? []
        let officialIDs = Set(officialItems.map(\.id))
        return officialItems + webItems + legacyItems.filter { !officialIDs.contains($0.id) }
    }

    /// Fractional progress callback (0.0–1.0, or nil when total is unknown).
    typealias ProgressHandler = @Sendable (Double?) -> Void

    func download(_ item: RemoteWallpaperItem, to directory: URL, onProgress: ProgressHandler? = nil) async throws -> URL {
        progressHandler.withLock { $0 = onProgress }
        defer { progressHandler.withLock { $0 = nil } }
        return try await download(item, to: directory)
    }

    private let progressHandler = LockedBox<ProgressHandler?>(nil)

    /// Streams `url` to a temporary file, reporting fractional progress.
    private func downloadToTemporaryFile(request: URLRequest, expectedSize: Int?) async throws -> URL {
        let (bytes, response) = try await session.bytes(for: request)
        try validate(response: response)

        let totalBytes: Int64? = {
            if response.expectedContentLength > 0 {
                return response.expectedContentLength
            }
            if let expectedSize, expectedSize > 0 {
                return Int64(expectedSize)
            }
            return nil
        }()

        let temporaryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("N0vaMuxDownload-\(UUID().uuidString)")
        FileManager.default.createFile(atPath: temporaryURL.path, contents: nil)
        let output = try FileHandle(forWritingTo: temporaryURL)
        defer {
            try? output.close()
        }

        var buffer = Data(capacity: 1 << 20)
        var received: Int64 = 0
        var lastReportedFraction = -1.0

        for try await byte in bytes {
            buffer.append(byte)
            if buffer.count >= 1 << 20 {
                try output.write(contentsOf: buffer)
                received += Int64(buffer.count)
                buffer.removeAll(keepingCapacity: true)

                if let handler = progressHandler.withLock({ $0 }) {
                    if let totalBytes {
                        let fraction = Double(received) / Double(totalBytes)
                        if fraction - lastReportedFraction >= 0.01 {
                            lastReportedFraction = fraction
                            handler(min(fraction, 1))
                        }
                    } else {
                        handler(nil)
                    }
                }
            }
        }

        if !buffer.isEmpty {
            try output.write(contentsOf: buffer)
        }
        try output.close()
        return temporaryURL
    }

    func download(_ item: RemoteWallpaperItem, to directory: URL) async throws -> URL {
        switch item.source {
        case .legacyMirror(let dataName, let chunkCount):
            return try await downloadLegacy(item, dataName: dataName, chunkCount: chunkCount, to: directory)
        case .directVideo(let url):
            return try await downloadDirectVideo(item, from: url, to: directory)
        case .officialNDF(let url):
            return try await downloadOfficialNDF(item, from: url, to: directory)
        case .webImage(let url):
            return try await downloadWebImage(item, from: url, to: directory)
        case .webZip(let url):
            return try await downloadWebZip(item, from: url, to: directory)
        }
    }

    /// Curated official web wallpapers (Genshin site news ZIPs, HoYoLAB posts)
    /// as regular catalog items so they flow through the same UI.
    func webCatalogItems() -> [RemoteWallpaperItem] {
        GenshinWebWallpaperCatalog.entries.compactMap { entry in
            guard let url = URL(string: entry.url) else {
                return nil
            }

            let title: String
            switch titleLanguage {
            case .english:
                title = entry.titleEnglish
            case .japanese:
                title = entry.titleJapanese.isEmpty ? entry.titleEnglish : entry.titleJapanese
            }

            return RemoteWallpaperItem(
                id: "web:genshin:\(entry.url)",
                title: title,
                game: .genshin,
                source: entry.kind == .zipArchive ? .webZip(url) : .webImage(url)
            )
        }
    }

    private func legacyCatalog() async throws -> [RemoteWallpaperItem] {
        let mappingURL = legacyBaseURL.appendingPathComponent("mapping_v2.txt")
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
                // Every curated legacy mirror entry is Genshin content today.
                return RemoteWallpaperItem(
                    id: key,
                    title: legacyTitle(for: key, index: index),
                    game: .genshin,
                    source: .legacyMirror(dataName: dataName, chunkCount: chunkCount)
                )
            }
    }

    private func legacyTitle(for key: String, index: Int) -> String {
        switch titleLanguage {
        case .english:
            return titlesByID[key] ?? String(format: "%02d N0va Desktop - %@", index + 1, key)
        case .japanese:
            return japaneseTitlesByLegacyID[key] ?? titlesByID[key] ?? String(format: "%02d N0va Desktop - %@", index + 1, key)
        }
    }

    private func officialCatalog() async throws -> [RemoteWallpaperItem] {
        var items: [RemoteWallpaperItem] = []
        var discoveredGroupKeys: [String] = []
        var seenLanguageCodes: Set<String> = []

        for group in officialGroups {
            var groupItemCount = 0
            for format in 0...3 {
                var currentPage = 1
                while currentPage <= 20 {
                    let data: Any
                    do {
                        data = try await requestOfficialGroupVideos(
                            groupKey: group.key,
                            format: format,
                            page: currentPage
                        )
                    } catch RemoteWallpaperError.emptyOfficialPage {
                        break
                    } catch {
                        break
                    }

                    let groupItems = officialItems(from: data, groupKey: group.key, game: group.game)
                    items.append(contentsOf: groupItems)
                    groupItemCount += groupItems.count

                    for dictionary in collectDictionaries(from: data) {
                        guard let entries = dictionary["lang_name"] as? [[String: Any]] else {
                            continue
                        }
                        for entry in entries {
                            if let language = entry["lang"] as? String {
                                seenLanguageCodes.insert(language)
                            }
                        }
                    }

                    let totalPage = totalPageCount(from: data) ?? currentPage
                    if groupItems.isEmpty || currentPage >= totalPage {
                        break
                    }
                    currentPage += 1
                }
            }
            if groupItemCount > 0 {
                discoveredGroupKeys.append("\(group.key)(\(groupItemCount))")
            }
        }

        NSLog("N0vaMux: discovered official group keys: %@", discoveredGroupKeys.joined(separator: ", "))
        NSLog("N0vaMux: lang codes seen in catalog: %@", seenLanguageCodes.sorted().joined(separator: ", "))

        var seen: Set<String> = []
        var seenSourceURLs: Set<String> = []
        return items.filter { item in
            guard !seen.contains(item.id) else {
                return false
            }
            if let sourceURL = item.source.url {
                guard !seenSourceURLs.contains(sourceURL.absoluteString) else {
                    return false
                }
                seenSourceURLs.insert(sourceURL.absoluteString)
            }
            seen.insert(item.id)
            return true
        }
    }

    private func requestOfficialGroupVideos(groupKey: String, format: Int, page: Int) async throws -> Any {
        var components = URLComponents(
            url: officialBaseURL.appendingPathComponent("listGroupVideos"),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            URLQueryItem(name: "app_id", value: officialAppID),
            URLQueryItem(name: "key", value: groupKey),
            URLQueryItem(name: "group_video_version", value: "0"),
            URLQueryItem(name: "format", value: String(format)),
            URLQueryItem(name: "current_page", value: String(page)),
            URLQueryItem(name: "page_size", value: "100")
        ]

        guard let url = components?.url else {
            throw RemoteWallpaperError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.setValue("N0vaDesktop/2.2.1.4", forHTTPHeaderField: "User-Agent")

        let (responseData, response) = try await session.data(for: request)
        try validate(response: response)

        guard
            let root = try JSONSerialization.jsonObject(with: responseData) as? [String: Any],
            root["data"] != nil
        else {
            throw RemoteWallpaperError.invalidResponse
        }

        guard let data = root["data"] as? [String: Any] else {
            throw RemoteWallpaperError.emptyOfficialPage
        }

        if let cipherText = data["cipher_text"] as? String {
            let decryptedData = try decryptOfficialCipherText(cipherText)
            return try JSONSerialization.jsonObject(with: decryptedData)
        }

        return data
    }

    private func officialItems(from object: Any, groupKey: String, game: WallpaperGame) -> [RemoteWallpaperItem] {
        let candidates = officialWallpaperDictionaries(from: object)
        return candidates.compactMap { dictionary in
            guard let videoURL = bestOfficialVideoURL(in: dictionary) else {
                return nil
            }

            let id: String
            if let videoID = stringValue(for: "vid", in: dictionary) ?? stringValue(for: "id", in: dictionary) {
                id = "official:\(groupKey):\(videoID)"
            } else {
                id = "official:\(groupKey):\(videoURL.absoluteString)"
            }

            let title = titleOverridesByID[id] ?? officialTitle(for: dictionary, game: game)
            let classificationText = officialClassificationText(for: dictionary, title: title)
            // The catalog carries structured game info in tags/author; keyword
            // classification is only the fallback for items without either.
            let resolvedGame = officialGame(from: dictionary)
                ?? WallpaperGame.classify(text: classificationText, defaultGame: game)
            return RemoteWallpaperItem(
                id: id,
                title: title,
                game: resolvedGame,
                source: officialSource(for: videoURL),
                sizeBytes: officialSizeBytes(for: videoURL, in: dictionary)
            )
        }
    }

    /// Resolves the game from the catalog's structured metadata: tag IDs
    /// first (stable numeric IDs), then the author name.
    private func officialGame(from dictionary: [String: Any]) -> WallpaperGame? {
        if let tags = dictionary["tags"] as? [[String: Any]] {
            let tagGames = tags.compactMap { tag in
                stringValue(for: "id", in: tag).flatMap { WallpaperGame.officialTagIDs[$0] }
            }
            for game in WallpaperGame.allCases where tagGames.contains(game) {
                return game
            }
        }

        if
            let author = dictionary["author"] as? String,
            let game = WallpaperGame.officialAuthors[author]
        {
            return game
        }

        return nil
    }

    private func officialWallpaperDictionaries(from object: Any) -> [[String: Any]] {
        guard let dictionary = object as? [String: Any] else {
            return []
        }

        if let list = dictionary["list"] as? [[String: Any]] {
            return list
        }

        if dictionary["sharpness_videos"] != nil || dictionary["preview_videos"] != nil {
            return [dictionary]
        }

        return collectDictionaries(from: object).filter {
            $0["sharpness_videos"] != nil || $0["preview_videos"] != nil
        }
    }

    private func totalPageCount(from object: Any) -> Int? {
        guard let dictionary = object as? [String: Any] else {
            return nil
        }

        if let value = intValue(for: "total_page", in: dictionary) {
            return value
        }

        for value in dictionary.values {
            if let totalPage = totalPageCount(from: value) {
                return totalPage
            }
        }

        return nil
    }

    private func collectDictionaries(from object: Any) -> [[String: Any]] {
        if let dictionary = object as? [String: Any] {
            var dictionaries = [dictionary]
            for value in dictionary.values {
                dictionaries.append(contentsOf: collectDictionaries(from: value))
            }
            return dictionaries
        }

        if let array = object as? [Any] {
            return array.flatMap(collectDictionaries)
        }

        return []
    }

    private func bestOfficialVideoURL(in dictionary: [String: Any]) -> URL? {
        let preferredKeys = ["video", "url", "preview_video"]
        for key in preferredKeys {
            if
                let value = dictionary[key] as? String,
                let url = URL(string: value),
                isPlayableVideoURL(url)
            {
                return url
            }
        }

        // sharpness_videos carries quality variants (Sp1920, Sp2K, ...);
        // prefer the highest quality playable one.
        let videoArrays = ["mp4_videos", "sharpness_videos", "preview_videos"]
        for key in videoArrays {
            guard let array = dictionary[key] as? [Any] else {
                continue
            }

            var candidates: [(sharpness: String, url: URL)] = []
            for entry in array {
                if let nested = entry as? [String: Any], let url = bestOfficialVideoURL(in: nested) {
                    candidates.append((stringValue(for: "sharpness", in: nested) ?? "", url))
                } else if
                    let value = entry as? String,
                    let url = URL(string: value),
                    isPlayableVideoURL(url)
                {
                    candidates.append(("", url))
                }
            }

            if let best = candidates.max(by: { sharpnessRank($0.sharpness) < sharpnessRank($1.sharpness) }) {
                return best.url
            }
        }

        return nil
    }

    /// Finds the byte size the catalog reports for the chosen video URL, so
    /// the UI can warn about large downloads (official files run into the
    /// hundreds of megabytes).
    private func officialSizeBytes(for url: URL, in dictionary: [String: Any]) -> Int? {
        for key in ["sharpness_videos", "preview_videos", "mp4_videos"] {
            guard let array = dictionary[key] as? [Any] else {
                continue
            }
            for entry in array {
                guard
                    let nested = entry as? [String: Any],
                    stringValue(for: "video", in: nested) == url.absoluteString,
                    let size = intValue(for: "size", in: nested)
                else {
                    continue
                }
                return size
            }
        }
        return nil
    }

    private func sharpnessRank(_ sharpness: String) -> Int {
        switch sharpness {
        case "Sp4K":
            return 4
        case "Sp2K":
            return 3
        case "Sp1920":
            return 2
        default:
            return sharpness.isEmpty ? 0 : 1
        }
    }

    private func intValue(for key: String, in dictionary: [String: Any]) -> Int? {
        if let value = dictionary[key] as? Int {
            return value
        }

        if let value = dictionary[key] as? String {
            return Int(value)
        }

        return nil
    }

    private func isPlayableVideoURL(_ url: URL) -> Bool {
        let path = url.path.lowercased()
        return path.hasSuffix(".mp4")
            || path.hasSuffix(".mov")
            || path.hasSuffix(".m4v")
            || isOfficialNDFURL(url)
    }

    private func officialSource(for url: URL) -> RemoteWallpaperItemSource {
        isOfficialNDFURL(url) ? .officialNDF(url) : .directVideo(url)
    }

    private func isOfficialNDFURL(_ url: URL) -> Bool {
        guard
            url.path.lowercased().hasSuffix(".ndf"),
            url.host?.lowercased().contains("n0va-static.mihoyo.com") == true
        else {
            return false
        }

        return true
    }

    private func officialTitle(for dictionary: [String: Any], game: WallpaperGame) -> String {
        let names = localizedNames(from: dictionary["lang_name"])

        switch titleLanguage {
        case .english:
            if let english = names["EN"] {
                return english
            }
            if let japanese = names["JA"] {
                return japanese
            }
        case .japanese:
            if let japanese = names["JA"] {
                return japanese
            }
            if let english = names["EN"] {
                return japaneseTitlesByEnglishTitle[english] ?? english
            }
        }

        if let english = names["EN"] {
            return english
        }

        for key in ["name", "title", "desc", "vid", "id"] {
            if let value = stringValue(for: key, in: dictionary), !value.isEmpty {
                return value
            }
        }

        return "\(game.displayName) Wallpaper"
    }

    private func officialClassificationText(for dictionary: [String: Any], title: String) -> String {
        var parts = [title]

        if let author = stringValue(for: "author", in: dictionary) {
            parts.append(author)
        }
        if let format = stringValue(for: "format", in: dictionary) {
            parts.append(format)
        }

        for key in ["lang_name", "tags", "filter_tags"] {
            parts.append(contentsOf: localizedNameValues(from: dictionary[key]))
        }

        return parts.joined(separator: " ")
    }

    private func localizedNameValues(from value: Any?) -> [String] {
        if let entries = value as? [[String: Any]] {
            return entries.flatMap { entry -> [String] in
                var names: [String] = []
                if let name = entry["name"] as? String, !name.isEmpty {
                    names.append(name)
                }
                names.append(contentsOf: localizedNameValues(from: entry["lang_name"]))
                return names
            }
        }

        if let array = value as? [Any] {
            return array.flatMap(localizedNameValues)
        }

        if let dictionary = value as? [String: Any] {
            var names: [String] = []
            if let name = dictionary["name"] as? String, !name.isEmpty {
                names.append(name)
            }
            names.append(contentsOf: localizedNameValues(from: dictionary["lang_name"]))
            return names
        }

        return []
    }

    /// Normalizes lang codes into "EN"/"JA"/"ZH" buckets; the API's exact
    /// codes vary (e.g. "en-us", "JA-JP", "jp"), so match loosely.
    private func localizedNames(from value: Any?) -> [String: String] {
        guard let entries = value as? [[String: Any]] else {
            return [:]
        }

        var names: [String: String] = [:]
        for entry in entries {
            guard
                let language = (entry["lang"] as? String)?.uppercased(),
                let name = entry["name"] as? String,
                !name.isEmpty
            else {
                continue
            }

            let bucket: String
            if language.contains("JA") || language.contains("JP") {
                bucket = "JA"
            } else if language.contains("EN") {
                bucket = "EN"
            } else if language.contains("ZH") || language.contains("CN") {
                bucket = "ZH"
            } else {
                bucket = language
            }
            if names[bucket] == nil {
                names[bucket] = name
            }
        }
        return names
    }

    private func stringValue(for key: String, in dictionary: [String: Any]) -> String? {
        if let value = dictionary[key] as? String {
            return value
        }

        if let value = dictionary[key] as? CustomStringConvertible {
            return value.description
        }

        return nil
    }

    private func decryptOfficialCipherText(_ cipherText: String) throws -> Data {
        guard let encryptedData = Data(base64Encoded: cipherText) else {
            throw RemoteWallpaperError.invalidCipherText
        }

        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("N0vaMuxOfficialAPI", isDirectory: true)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)

        let inputURL = temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let outputURL = temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {
            try? FileManager.default.removeItem(at: inputURL)
            try? FileManager.default.removeItem(at: outputURL)
        }

        try encryptedData.write(to: inputURL)

        let keyHex = officialAPIKey.data(using: .utf8)?.map { String(format: "%02x", $0) }.joined() ?? ""
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/openssl")
        process.arguments = [
            "enc",
            "-d",
            "-aes-128-cbc",
            "-K",
            keyHex,
            "-iv",
            keyHex,
            "-in",
            inputURL.path,
            "-out",
            outputURL.path
        ]

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw RemoteWallpaperError.invalidCipherText
        }

        return try Data(contentsOf: outputURL)
    }

    private func downloadLegacy(
        _ item: RemoteWallpaperItem,
        dataName: String,
        chunkCount: Int,
        to directory: URL
    ) async throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let destinationURL = directory.appendingPathComponent("\(safeFilename(item.title)).mp4")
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
            if chunkCount > 0 {
                for index in 1...chunkCount {
                    let chunkURL = legacyBaseURL.appendingPathComponent("game/\(dataName).ndf_chunk\(index)")
                    let data = try await downloadData(from: chunkURL)
                    try output.write(contentsOf: index == 1 ? data.dropFirst(2) : data)
                }
            } else {
                let url = legacyBaseURL.appendingPathComponent("game/\(dataName).ndf")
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

    private func downloadDirectVideo(_ item: RemoteWallpaperItem, from url: URL, to directory: URL) async throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let extensionName = url.pathExtension.isEmpty ? "mp4" : url.pathExtension
        let destinationURL = directory.appendingPathComponent("\(officialFilename(for: item)).\(extensionName)")
        let temporaryURL = destinationURL.appendingPathExtension("download")

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            return destinationURL
        }

        if FileManager.default.fileExists(atPath: temporaryURL.path) {
            try FileManager.default.removeItem(at: temporaryURL)
        }

        let downloadedURL = try await downloadToTemporaryFile(request: URLRequest(url: url), expectedSize: item.sizeBytes)
        try FileManager.default.moveItem(at: downloadedURL, to: temporaryURL)
        try FileManager.default.moveItem(at: temporaryURL, to: destinationURL)
        try validatePlayableVideo(at: destinationURL)
        return destinationURL
    }

    private func downloadOfficialNDF(_ item: RemoteWallpaperItem, from url: URL, to directory: URL) async throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let destinationURL = directory.appendingPathComponent("\(officialFilename(for: item)).mp4")
        let temporaryURL = destinationURL.appendingPathExtension("download")

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            return destinationURL
        }

        if FileManager.default.fileExists(atPath: temporaryURL.path) {
            try FileManager.default.removeItem(at: temporaryURL)
        }

        var request = URLRequest(url: url)
        request.setValue("N0vaDesktop/2.2.1.4", forHTTPHeaderField: "User-Agent")
        request.setValue("https://n0va.mihoyo.com/", forHTTPHeaderField: "Referer")

        let downloadedURL = try await downloadToTemporaryFile(request: request, expectedSize: item.sizeBytes)
        defer {
            try? FileManager.default.removeItem(at: downloadedURL)
        }
        try writeMP4NormalizingNDF(from: downloadedURL, to: temporaryURL)
        try FileManager.default.moveItem(at: temporaryURL, to: destinationURL)
        try validatePlayableVideo(at: destinationURL)
        return destinationURL
    }

    private func downloadWebImage(_ item: RemoteWallpaperItem, from url: URL, to directory: URL) async throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let extensionName = url.pathExtension.isEmpty ? "png" : url.pathExtension
        let destinationURL = directory.appendingPathComponent("\(officialFilename(for: item)).\(extensionName)")

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            return destinationURL
        }

        let (downloadedURL, response) = try await session.download(from: url)
        try validate(response: response)
        try FileManager.default.moveItem(at: downloadedURL, to: destinationURL)
        return destinationURL
    }

    private func downloadWebZip(_ item: RemoteWallpaperItem, from url: URL, to directory: URL) async throws -> URL {
        let extractionDirectory = directory.appendingPathComponent(officialFilename(for: item), isDirectory: true)

        // Already extracted: reuse the best image from the previous run.
        if
            FileManager.default.fileExists(atPath: extractionDirectory.path),
            let best = bestImageURL(in: extractionDirectory)
        {
            return best
        }

        let (downloadedURL, response) = try await session.download(from: url)
        try validate(response: response)

        try FileManager.default.createDirectory(at: extractionDirectory, withIntermediateDirectories: true)
        let zipURL = extractionDirectory.appendingPathComponent("archive.zip")
        if FileManager.default.fileExists(atPath: zipURL.path) {
            try FileManager.default.removeItem(at: zipURL)
        }
        try FileManager.default.moveItem(at: downloadedURL, to: zipURL)
        defer {
            try? FileManager.default.removeItem(at: zipURL)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", zipURL.path, extractionDirectory.path]
        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0, let best = bestImageURL(in: extractionDirectory) else {
            throw RemoteWallpaperError.invalidVideo
        }

        return best
    }

    /// Picks the largest landscape image from an extracted wallpaper pack
    /// (packs bundle desktop and mobile variants; desktop is what we want).
    private func bestImageURL(in directory: URL) -> URL? {
        guard
            let enumerator = FileManager.default.enumerator(
                at: directory,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            )
        else {
            return nil
        }

        var best: (url: URL, area: Int)?
        for case let fileURL as URL in enumerator {
            guard WallpaperMedia.imageExtensions.contains(fileURL.pathExtension.lowercased()) else {
                continue
            }

            guard
                let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil),
                let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                let width = properties[kCGImagePropertyPixelWidth] as? Int,
                let height = properties[kCGImagePropertyPixelHeight] as? Int,
                width >= height
            else {
                continue
            }

            let area = width * height
            if best == nil || area > best!.area {
                best = (fileURL, area)
            }
        }

        return best?.url
    }

    private func writeMP4NormalizingNDF(from sourceURL: URL, to destinationURL: URL) throws {
        let source = try FileHandle(forReadingFrom: sourceURL)
        defer {
            try? source.close()
        }

        let header = try source.read(upToCount: 4096) ?? Data()
        let trimOffset = mp4StartOffset(in: header)

        try source.seek(toOffset: UInt64(trimOffset))
        FileManager.default.createFile(atPath: destinationURL.path, contents: nil)
        let destination = try FileHandle(forWritingTo: destinationURL)
        defer {
            try? destination.close()
        }

        while true {
            let chunk = try source.read(upToCount: 1024 * 1024) ?? Data()
            if chunk.isEmpty {
                break
            }
            try destination.write(contentsOf: chunk)
        }
    }

    private func mp4StartOffset(in data: Data) -> Int {
        let marker = Data("ftyp".utf8)
        guard
            let markerRange = data.range(of: marker),
            markerRange.lowerBound >= 4
        else {
            return 0
        }

        return markerRange.lowerBound - 4
    }

    private func validatePlayableVideo(at url: URL) throws {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true

        do {
            _ = try generator.copyCGImage(at: .zero, actualTime: nil)
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw RemoteWallpaperError.invalidVideo
        }
    }

    // Game-prefixed filename for official downloads; localized titles alone
    // could collide across games now that the group prefix is gone.
    private func officialFilename(for item: RemoteWallpaperItem) -> String {
        safeFilename("\(item.game.displayName) - \(item.title)")
    }

    private func safeFilename(_ title: String) -> String {
        let invalidCharacters = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let cleaned = title
            .components(separatedBy: invalidCharacters)
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "N0va Wallpaper" : cleaned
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
