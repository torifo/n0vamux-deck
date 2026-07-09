import Foundation

/// The HoYoverse game a wallpaper belongs to.
/// `allCases` order is the priority order used for menu sections and shuffles.
enum WallpaperGame: String, CaseIterable, Sendable {
    case genshin
    case starRail
    case zenless
    case honkai3
    case gakuen2
    case themis
    case lumi
    case other

    /// Authoritative mapping from the official catalog's `tags[].id`.
    /// Confirmed against the live API (2026-07): 5=原神, 8=星穹铁道, 9=绝区零,
    /// 4=崩坏3, 2=崩坏学园2, 1=未定事件簿, 3=yoyo鹿鸣.
    static let officialTagIDs: [String: WallpaperGame] = [
        "5": .genshin,
        "8": .starRail,
        "9": .zenless,
        "4": .honkai3,
        "2": .gakuen2,
        "1": .themis,
        "3": .lumi
    ]

    /// Fallback mapping from the official catalog's `author` field.
    static let officialAuthors: [String: WallpaperGame] = [
        "原神": .genshin,
        "崩坏星穹铁道": .starRail,
        "绝区零": .zenless,
        "崩坏3": .honkai3,
        "崩坏学园2": .gakuen2,
        "未定事件簿": .themis,
        "yoyo鹿鸣": .lumi
    ]

    /// Classifies a wallpaper title into a game using known character and
    /// franchise keywords. The official "game" group mixes several HoYoverse
    /// titles (e.g. "Silver Wolf LV.999" is Star Rail), so the group key alone
    /// is only a default. Unmatched titles keep `defaultGame`.
    static func classify(text: String, defaultGame: WallpaperGame) -> WallpaperGame {
        let lowered = text.lowercased()

        for (keyword, game) in keywordGames where lowered.contains(keyword) {
            return game
        }

        return defaultGame
    }

    /// Keyword → game table. Keywords are matched case-insensitively as
    /// substrings, so keep them distinctive (character names, franchise words).
    private static let keywordGames: [(String, WallpaperGame)] = [
        // Honkai: Star Rail — franchise words
        ("star rail", .starRail), ("スターレイル", .starRail), ("astral express", .starRail),
        ("amphoreus", .starRail), ("penacony", .starRail), ("trailblaze", .starRail),
        ("honkai: star rail", .starRail), ("崩壊：スターレイル", .starRail),
        ("崩坏：星穹铁道", .starRail), ("崩坏星穹铁道", .starRail), ("星穹铁道", .starRail),
        // Honkai: Star Rail — characters
        ("silver wolf", .starRail), ("銀狼", .starRail), ("kafka", .starRail),
        ("jingliu", .starRail), ("firefly", .starRail), ("sparkle", .starRail),
        ("acheron", .starRail), ("himeko", .starRail), ("march 7th", .starRail),
        ("dan heng", .starRail), ("stelle", .starRail), ("caelus", .starRail),
        ("herta", .starRail), ("fu xuan", .starRail), ("topaz", .starRail),
        ("ruan mei", .starRail), ("black swan", .starRail), ("aventurine", .starRail),
        ("boothill", .starRail),
        ("feixiao", .starRail), ("lingsha", .starRail), ("rappa", .starRail),
        ("fugue", .starRail), ("aglaea", .starRail),
        ("mydei", .starRail), ("tribbie", .starRail), ("castorice", .starRail),
        ("anaxa", .starRail), ("hyacine", .starRail), ("phainon", .starRail),
        ("cerydra", .starRail), ("hysilens", .starRail), ("evernight", .starRail),
        // Zenless Zone Zero — franchise words
        ("zenless", .zenless), ("ゼンレス", .zenless), ("new eridu", .zenless),
        ("bangboo", .zenless), ("ボンプ", .zenless),
        ("victoria housekeeping", .zenless), ("krampus", .zenless),
        ("zenless zone zero", .zenless), ("ゼンレスゾーンゼロ", .zenless),
        ("ゼンゼロ", .zenless), ("绝区零", .zenless), ("絕區零", .zenless),
        // Zenless Zone Zero — characters
        ("ellen joe", .zenless), ("zhu yuan", .zenless), ("jane doe", .zenless),
        ("burnice", .zenless), ("miyabi", .zenless), ("nicole demara", .zenless),
        ("anby", .zenless), ("nekomata", .zenless), ("hoshimi", .zenless),
        ("qingyi", .zenless),
        ("harumasa", .zenless), ("soukaku", .zenless), ("lycaon", .zenless),
        ("astra yao", .zenless),
        ("yixuan", .zenless), ("pulchra", .zenless),
        // Genshin Impact — franchise words
        ("genshin", .genshin), ("原神", .genshin), ("teyvat", .genshin),
        ("mondstadt", .genshin), ("liyue", .genshin), ("inazuma", .genshin),
        ("sumeru", .genshin), ("fontaine", .genshin), ("natlan", .genshin),
        // Genshin Impact — characters
        ("hu tao", .genshin), ("klee", .genshin), ("kazuha", .genshin),
        ("kokomi", .genshin), ("zhongli", .genshin), ("ganyu", .genshin),
        ("keqing", .genshin), ("raiden shogun", .genshin), ("eula", .genshin),
        ("childe", .genshin), ("xiangling", .genshin), ("gorou", .genshin),
        ("beidou", .genshin), ("furina", .genshin), ("navia", .genshin),
        ("arlecchino", .genshin), ("neuvillette", .genshin), ("nahida", .genshin),
        ("nilou", .genshin), ("mavuika", .genshin), ("citlali", .genshin),
        ("venti", .genshin), ("ningguang", .genshin), ("yelan", .genshin),
        ("ayaka", .genshin), ("yoimiya", .genshin), ("shenhe", .genshin),
        // Lumi (N0va Desktop mascot)
        ("lumi", .lumi), ("鹿鸣", .lumi), ("鹿鳴", .lumi)
    ]

    var displayName: String {
        switch self {
        case .genshin:
            return "Genshin Impact"
        case .starRail:
            return "Honkai: Star Rail"
        case .zenless:
            return "Zenless Zone Zero"
        case .honkai3:
            return "Honkai Impact 3rd"
        case .gakuen2:
            return "Houkai Gakuen 2"
        case .themis:
            return "Tears of Themis"
        case .lumi:
            return "Lumi"
        case .other:
            return "Other"
        }
    }

    func displayName(language: WallpaperTitleLanguage) -> String {
        guard language == .japanese else {
            return displayName
        }

        switch self {
        case .genshin:
            return "原神"
        case .starRail:
            return "崩壊：スターレイル"
        case .zenless:
            return "ゼンレスゾーンゼロ"
        case .honkai3:
            return "崩壊3rd"
        case .gakuen2:
            return "崩壊学園2"
        case .themis:
            return "未定事件簿"
        case .lumi:
            return "Lumi"
        case .other:
            return "その他"
        }
    }
}
