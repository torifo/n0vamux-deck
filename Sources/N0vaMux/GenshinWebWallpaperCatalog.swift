import Foundation

struct GenshinWebWallpaper: Sendable {
    let titleEnglish: String
    let titleJapanese: String
    let url: String        // direct .zip / .png / .jpg URL
    let kind: Kind         // .zipArchive or .image
    let publishedAt: String // "YYYY-MM-DD" if known, else ""
    enum Kind: Sendable { case zipArchive, image }
}

enum GenshinWebWallpaperCatalog {
    static let entries: [GenshinWebWallpaper] = [
    GenshinWebWallpaper(
        titleEnglish: "\"A Moonlit Destined Companion\" Wallpaper Released (1/7)",
        titleJapanese: "「月光に照らされし『運命の人』」壁紙配布 (1/7)",
        url: "https://fastcdn.hoyoverse.com/content-v2/hk4e/159337/54b493f799071cf2050b919305288d5d_231507632766995316.jpg",
        kind: .image,
        publishedAt: "2025-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "\"A Moonlit Destined Companion\" Wallpaper Released (2/7)",
        titleJapanese: "「月光に照らされし『運命の人』」壁紙配布 (2/7)",
        url: "https://fastcdn.hoyoverse.com/content-v2/hk4e/159337/c10008e681e99bc7382dfe5181c1c5d3_1569658554317944314.jpg",
        kind: .image,
        publishedAt: "2025-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "\"A Moonlit Destined Companion\" Wallpaper Released (3/7)",
        titleJapanese: "「月光に照らされし『運命の人』」壁紙配布 (3/7)",
        url: "https://fastcdn.hoyoverse.com/content-v2/hk4e/159337/b4299e2631eba3eda78a8a99f1d089c0_4473262650093462873.jpg",
        kind: .image,
        publishedAt: "2025-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "\"A Moonlit Destined Companion\" Wallpaper Released (4/7)",
        titleJapanese: "「月光に照らされし『運命の人』」壁紙配布 (4/7)",
        url: "https://fastcdn.hoyoverse.com/content-v2/hk4e/159337/f6290aaf3f8120ddf0d67ad688ddc5b9_3377308911559324583.jpg",
        kind: .image,
        publishedAt: "2025-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "\"A Moonlit Destined Companion\" Wallpaper Released (5/7)",
        titleJapanese: "「月光に照らされし『運命の人』」壁紙配布 (5/7)",
        url: "https://fastcdn.hoyoverse.com/content-v2/hk4e/159337/c93f617ea06d630d3a0bf6b4bb56db43_7856692493674355949.jpg",
        kind: .image,
        publishedAt: "2025-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "\"A Moonlit Destined Companion\" Wallpaper Released (6/7)",
        titleJapanese: "「月光に照らされし『運命の人』」壁紙配布 (6/7)",
        url: "https://fastcdn.hoyoverse.com/content-v2/hk4e/159337/623d82751ff1e9c4ce6d89dc2419ce75_6825719013032936100.jpg",
        kind: .image,
        publishedAt: "2025-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "\"A Moonlit Destined Companion\" Wallpaper Released (7/7)",
        titleJapanese: "「月光に照らされし『運命の人』」壁紙配布 (7/7)",
        url: "https://fastcdn.hoyoverse.com/content-v2/hk4e/159337/07a062cb24b6695e3465d9b4ebb01d6e_865060842908727305.jpg",
        kind: .image,
        publishedAt: "2025-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.3 Key Visual Wallpaper Released (1/4)",
        titleJapanese: "Ver.3.3キービジュアル壁紙公開！ (1/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/12/29/5e54739ee30c312e5ffaa2dffb0be29f_502962143667683626.jpg",
        kind: .image,
        publishedAt: "2023-01-06"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.3 Key Visual Wallpaper Released (2/4)",
        titleJapanese: "Ver.3.3キービジュアル壁紙公開！ (2/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/12/29/69e1c8b28eee2111798bb735aa7d220e_3573080017378022403.jpg",
        kind: .image,
        publishedAt: "2023-01-06"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.3 Key Visual Wallpaper Released (3/4)",
        titleJapanese: "Ver.3.3キービジュアル壁紙公開！ (3/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/12/29/8f33e421a2b989d323e8b4f7ec26ecc6_14022103574083019.jpg",
        kind: .image,
        publishedAt: "2023-01-06"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.3 Key Visual Wallpaper Released (4/4)",
        titleJapanese: "Ver.3.3キービジュアル壁紙公開！ (4/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/12/29/3fcc385f77d975b75cbd23db758a29a9_1811363350316053314.jpg",
        kind: .image,
        publishedAt: "2023-01-06"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.2 Key Visual Wallpaper Released (1/4)",
        titleJapanese: "Ver.3.2キービジュアル壁紙公開！ (1/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/11/24/faa8b9055ee121db76bf10ec1ff4018a_6602655849735647329.jpg",
        kind: .image,
        publishedAt: "2022-11-24"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.2 Key Visual Wallpaper Released (2/4)",
        titleJapanese: "Ver.3.2キービジュアル壁紙公開！ (2/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/11/24/1cb7ebc4e9526f6f657b433f07269923_7999837436595593102.jpg",
        kind: .image,
        publishedAt: "2022-11-24"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.2 Key Visual Wallpaper Released (3/4)",
        titleJapanese: "Ver.3.2キービジュアル壁紙公開！ (3/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/11/24/b3d39967093d2ef53539ea5843230667_422718613925946346.jpg",
        kind: .image,
        publishedAt: "2022-11-24"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.2 Key Visual Wallpaper Released (4/4)",
        titleJapanese: "Ver.3.2キービジュアル壁紙公開！ (4/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/11/24/eb4472bfd4750da9ee19abbb1d1a14fe_6527645548479453017.jpg",
        kind: .image,
        publishedAt: "2022-11-24"
    ),
    GenshinWebWallpaper(
        titleEnglish: "2nd Anniversary & Ver.3.1 Key Visual Wallpapers Released (1/6)",
        titleJapanese: "二周年記念壁紙とVer.3.1キービジュアル壁紙公開！ (1/6)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/10/19/45ea50cb058d3e45c3fc03b4e9c3ecfd_4146636008703980970.jpg",
        kind: .image,
        publishedAt: "2022-10-19"
    ),
    GenshinWebWallpaper(
        titleEnglish: "2nd Anniversary & Ver.3.1 Key Visual Wallpapers Released (2/6)",
        titleJapanese: "二周年記念壁紙とVer.3.1キービジュアル壁紙公開！ (2/6)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/10/19/e93287cf8575cda27eff0ebd69defde4_6419555837996027908.jpg",
        kind: .image,
        publishedAt: "2022-10-19"
    ),
    GenshinWebWallpaper(
        titleEnglish: "2nd Anniversary & Ver.3.1 Key Visual Wallpapers Released (3/6)",
        titleJapanese: "二周年記念壁紙とVer.3.1キービジュアル壁紙公開！ (3/6)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/10/19/c98cb97db8a68a0fb7e427222bd0aec1_915640605464557002.jpg",
        kind: .image,
        publishedAt: "2022-10-19"
    ),
    GenshinWebWallpaper(
        titleEnglish: "2nd Anniversary & Ver.3.1 Key Visual Wallpapers Released (4/6)",
        titleJapanese: "二周年記念壁紙とVer.3.1キービジュアル壁紙公開！ (4/6)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/10/19/6526496e0460790988b32b2fce7c7117_3889336553108478889.jpg",
        kind: .image,
        publishedAt: "2022-10-19"
    ),
    GenshinWebWallpaper(
        titleEnglish: "2nd Anniversary & Ver.3.1 Key Visual Wallpapers Released (5/6)",
        titleJapanese: "二周年記念壁紙とVer.3.1キービジュアル壁紙公開！ (5/6)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/10/19/d4219e075903a65fe21fc00d4b0e7d03_7522347555869261969.jpg",
        kind: .image,
        publishedAt: "2022-10-19"
    ),
    GenshinWebWallpaper(
        titleEnglish: "2nd Anniversary & Ver.3.1 Key Visual Wallpapers Released (6/6)",
        titleJapanese: "二周年記念壁紙とVer.3.1キービジュアル壁紙公開！ (6/6)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/10/19/4446224b90a507f35b65a3050ff9305f_7284732626997654169.jpg",
        kind: .image,
        publishedAt: "2022-10-19"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.0 Key Visual Wallpaper Released (1/4)",
        titleJapanese: "Ver.3.0キービジュアル壁紙公開！ (1/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/09/09/46f54e20e35c0badc33a31a6ad3e3847_4024219007401319562.jpg",
        kind: .image,
        publishedAt: "2022-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.0 Key Visual Wallpaper Released (2/4)",
        titleJapanese: "Ver.3.0キービジュアル壁紙公開！ (2/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/09/09/6f5d3402f2cb5731a77f572480b89df7_7023296543852889207.jpg",
        kind: .image,
        publishedAt: "2022-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.0 Key Visual Wallpaper Released (3/4)",
        titleJapanese: "Ver.3.0キービジュアル壁紙公開！ (3/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/09/09/a5f0b2d3ebc4cc7717428b0d9ec9d170_5005499516641011541.jpg",
        kind: .image,
        publishedAt: "2022-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.3.0 Key Visual Wallpaper Released (4/4)",
        titleJapanese: "Ver.3.0キービジュアル壁紙公開！ (4/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/09/09/7f4d0153f9a14dccfe9ee54be89a053b_4062360068849806194.jpg",
        kind: .image,
        publishedAt: "2022-09-09"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.8 Key Visual Wallpaper Released (1/4)",
        titleJapanese: "Ver.2.8キービジュアル壁紙公開！ (1/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/08/04/bb49e69f607e0d6f98f452907babe556_9221578720565088798.jpg",
        kind: .image,
        publishedAt: "2022-08-04"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.8 Key Visual Wallpaper Released (2/4)",
        titleJapanese: "Ver.2.8キービジュアル壁紙公開！ (2/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/08/04/a61822452a44fe96fcb95f64bd3b8179_1751222371339390615.jpg",
        kind: .image,
        publishedAt: "2022-08-04"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.8 Key Visual Wallpaper Released (3/4)",
        titleJapanese: "Ver.2.8キービジュアル壁紙公開！ (3/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/08/04/a0211fc302a72a75babfb4066b5606af_7828395825561824511.jpg",
        kind: .image,
        publishedAt: "2022-08-04"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.8 Key Visual Wallpaper Released (4/4)",
        titleJapanese: "Ver.2.8キービジュアル壁紙公開！ (4/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/08/04/f865140f8cff62bc28898cda2d55be8f_3127425414093217821.jpg",
        kind: .image,
        publishedAt: "2022-08-04"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.7 Key Visual Wallpaper Released (1/4)",
        titleJapanese: "Ver.2.7キービジュアル壁紙公開！ (1/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/06/27/1b9622b23fe28f89b4cdf92b7541b5ef_7319612342012602022.jpg",
        kind: .image,
        publishedAt: "2022-06-27"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.7 Key Visual Wallpaper Released (2/4)",
        titleJapanese: "Ver.2.7キービジュアル壁紙公開！ (2/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/06/27/65b19de1c61f2d43277c272dc855d701_7406598508247209724.jpg",
        kind: .image,
        publishedAt: "2022-06-27"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.7 Key Visual Wallpaper Released (3/4)",
        titleJapanese: "Ver.2.7キービジュアル壁紙公開！ (3/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/06/27/92733f8efc3217747cbff2e5adf0e555_8411036473509360081.jpg",
        kind: .image,
        publishedAt: "2022-06-27"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.7 Key Visual Wallpaper Released (4/4)",
        titleJapanese: "Ver.2.7キービジュアル壁紙公開！ (4/4)",
        url: "https://act-webstatic.hoyoverse.com/upload/contentweb/2022/06/27/2c755d3d593f7470107d4d50297c749a_1199660788698648575.jpg",
        kind: .image,
        publishedAt: "2022-06-27"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Web Event \"Elegant Journey with a Gentle Breeze\" Wallpaper Released",
        titleJapanese: "Webイベント「そよ風と共に雅遊」壁紙公開",
        url: "https://webstatic-sea.hoyoverse.com/upload/static-resource/2022/04/27/546b1e858b2f28bf50777b359eb9681a_3410684290465687795.zip",
        kind: .zipArchive,
        publishedAt: "2022-04-27"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.6 Key Visual & \"Radiant Garden of Asters\" Event Wallpaper Released",
        titleJapanese: "Ver.2.6キービジュアル＆「華やぐ紫苑の庭」イベントの壁紙公開！",
        url: "https://webstatic-sea.hoyoverse.com/upload/static-resource/2022/04/27/91179c7ed251d8e69331e0ae13122b7c_2065396656243462059.zip",
        kind: .zipArchive,
        publishedAt: "2022-04-27"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.5 Key Visual Wallpaper Released",
        titleJapanese: "Ver.2.5キービジュアル壁紙公開！",
        url: "https://webstatic-sea.hoyoverse.com/upload/static-resource/2022/03/11/21a5d086e554635e262f1c5819a8ea8d_7790136108510866288.zip",
        kind: .zipArchive,
        publishedAt: "2022-03-11"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.3 and Ver.2.4 Key Visual Wallpapers Released",
        titleJapanese: "Ver.2.3とVer.2.4キービジュアル壁紙公開！",
        url: "https://webstatic-sea.hoyoverse.com/upload/static-resource/2022/02/23/f0931cf57c3b3ccf42126aa5223d837d_7322803646902803186.zip",
        kind: .zipArchive,
        publishedAt: "2022-02-23"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Enkanomiya Area Wallpaper Released",
        titleJapanese: "淵下宮エリアの壁紙配布",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2022/01/13/a9f29777939a33ae80b000fe04029dc5_3562684365394761195.zip",
        kind: .zipArchive,
        publishedAt: "2022-01-13"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.1 and Ver.2.2 Key Visual Wallpapers Released (Updated Nov 10)",
        titleJapanese: "Ver.2.1とVer.2.2キービジュアル壁紙公開！（11月10日更新済み）",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2021/11/10/4866f145783f1b1b03b0b5713be0b6f2_2582748626503159962.zip",
        kind: .zipArchive,
        publishedAt: "2021-11-05"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Event \"Summer Festival Commemorative Photo\" Wallpaper Released",
        titleJapanese: "イベント「夏祭りの記念写真」の壁紙公開！",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2021/08/17/ba047481d46c37953b0bfb829f2d8a89_2686619623706760638.zip",
        kind: .zipArchive,
        publishedAt: "2021-08-17"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.2.0 \"Immovable God and the Eternal Euthymia\" Key Visual Wallpaper Released",
        titleJapanese: "Ver.2.0「鳴神不動、泡影を滅す」キービジュアル壁紙公開！",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2021/08/12/7c34313fb535f032f7934ab51a8c7b0a_2145875670136300546.zip",
        kind: .zipArchive,
        publishedAt: "2021-08-12"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Event \"Wonders of the World\" Wallpaper Released",
        titleJapanese: "イベント「旅の絵本」の壁紙公開！",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2021/07/13/9833168481e4376cf3112ddc1ef4e722_4217879586945257615.zip",
        kind: .zipArchive,
        publishedAt: "2021-07-13"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Kaedehara Kazuha Character Demo Wallpaper Released",
        titleJapanese: "楓原万葉エピソード動画の壁紙公開！",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2021/07/02/d4ff92db106339408ab2afa84079fa77_9043930065041468051.zip",
        kind: .zipArchive,
        publishedAt: "2021-07-01"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Ver.1.6 \"Midsummer Island Adventure\" Key Visual Wallpaper Released",
        titleJapanese: "Ver.1.6「真夏！島？大冒険！」キービジュアル壁紙公開！",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2021/06/18/46701002cda9ee121229f17aae96bf87_9207995448604832464.zip",
        kind: .zipArchive,
        publishedAt: "2021-06-18"
    ),
    GenshinWebWallpaper(
        titleEnglish: "Genshin Impact Desktop Wallpapers Released",
        titleJapanese: "原神デスクトップ用壁紙初公開！",
        url: "https://webstatic-sea.mihoyo.com/upload/static-resource/2021/02/10/02759a2bce8e363338f2d4859df1f781_1422416748542760102.zip",
        kind: .zipArchive,
        publishedAt: "2021-02-10"
    ),
    ]
}
