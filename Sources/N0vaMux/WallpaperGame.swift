import Foundation

/// The HoYoverse game a wallpaper belongs to.
/// `allCases` order is the priority order used for menu sections and shuffles.
enum WallpaperGame: String, CaseIterable, Sendable {
    case genshin
    case starRail
    case zenless
    case lumi
    case other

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
        case .lumi:
            return "Lumi"
        case .other:
            return "その他"
        }
    }
}
