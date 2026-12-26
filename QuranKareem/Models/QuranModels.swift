import SwiftUI

// MARK: - Brand & Mushaf Palette

enum MushafTheme {
    /// Primary dark blue (#0B2545)
    static let darkBlue = Color(hex: 0x0B2545)
    /// Rich royal navy used for cards and subtle depth
    static let royalBlue = Color(hex: 0x134074)
    /// Accent light blue (#5FA8D3)
    static let accentBlue = Color(hex: 0x5FA8D3)
    /// Bright turquoise-sky highlight for ornamental borders
    static let skyBlue = Color(hex: 0x89C2E3)
    /// Pale blue frame wash
    static let paleBlue = Color(hex: 0xD8ECF7)
    /// Very soft cool-ivory paper background (authentic printed look)
    static let mushafPaper = Color(hex: 0xF7FAFD)
    /// Subtle inner page tint for opening spread
    static let openingPaper = Color(hex: 0xF2F7FC)
    /// Refined muted gold accent for classic Mushaf illumination
    static let ornamentGold = Color(hex: 0xC9A45C)
    /// Bright warm gold for bookmarks & highlights
    static let bookmarkGold = Color(hex: 0xE2BC6B)
    /// Deep ink blue-charcoal for UI headers
    static let headerInk = Color(hex: 0x0B2545)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

extension Int {
    /// Converts Western digits to Eastern Arabic-Indic numerals (e.g. 604 -> ٦٠٤)
    var arabicDigits: String {
        let mapping: [Character: Character] = [
            "0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤",
            "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"
        ]
        return String(String(self).map { mapping[$0] ?? $0 })
    }
}

// MARK: - Canonical Quran Metadata Models

struct SurahInfo: Codable, Identifiable, Equatable {
    let id: Int
    let name: String
    let plainName: String
    let englishName: String
    let ayahCount: Int
    let revelationType: String
    let startPage: Int
}

struct JuzStart: Codable, Identifiable, Equatable {
    let id: Int
    let startPage: Int
}

struct HizbQuarter: Codable, Identifiable, Equatable {
    var id: Int { index }
    let index: Int
    let hizb: Int
    let quarter: Int   // 0 = Hizb start, 1 = 1/4, 2 = 1/2, 3 = 3/4
    let page: Int
    let surah: Int
    let ayah: Int
}

private struct RawQuranMeta: Codable {
    let totalPages: Int
    let surahs: [SurahInfo]
    let juzs: [JuzStart]
    let hizbQuarters: [HizbQuarter]
    let pageStartSurahs: [Int]
}

final class QuranMetadata {
    static let shared = QuranMetadata()

    let totalPages: Int
    let surahs: [SurahInfo]
    let juzs: [JuzStart]
    let hizbQuarters: [HizbQuarter]
    private let pageStartSurahs: [Int]
    private let hizbByPage: [Int: HizbQuarter]
    private let surahById: [Int: SurahInfo]

    private static let juzOrdinalNames: [String] = [
        "الأول", "الثاني", "الثالث", "الرابع", "الخامس",
        "السادس", "السابع", "الثامن", "التاسع", "العاشر",
        "الحادي عشر", "الثاني عشر", "الثالث عشر", "الرابع عشر", "الخامس عشر",
        "السادس عشر", "السابع عشر", "الثامن عشر", "التاسع عشر", "العشرون",
        "الحادي والعشرون", "الثاني والعشرون", "الثالث والعشرون", "الرابع والعشرون", "الخامس والعشرون",
        "السادس والعشرون", "السابع والعشرون", "الثامن والعشرون", "التاسع والعشرون", "الثلاثون"
    ]

    private init() {
        if let url = Bundle.main.url(forResource: "QuranMeta", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(RawQuranMeta.self, from: data) {
            self.totalPages = decoded.totalPages
            self.surahs = decoded.surahs
            self.juzs = decoded.juzs
            self.hizbQuarters = decoded.hizbQuarters
            self.pageStartSurahs = decoded.pageStartSurahs
        } else {
            self.totalPages = 604
            self.surahs = [
                SurahInfo(id: 1, name: "الفَاتِحَةِ", plainName: "الفاتحة", englishName: "Al-Fatiha", ayahCount: 7, revelationType: "مكية", startPage: 1)
            ]
            self.juzs = [JuzStart(id: 1, startPage: 1)]
            self.hizbQuarters = []
            self.pageStartSurahs = []
        }

        var map: [Int: HizbQuarter] = [:]
        for hq in self.hizbQuarters {
            if map[hq.page] == nil {
                map[hq.page] = hq
            }
        }
        self.hizbByPage = map

        var sMap: [Int: SurahInfo] = [:]
        for s in self.surahs {
            sMap[s.id] = s
        }
        self.surahById = sMap
    }

    func surah(forPage page: Int) -> SurahInfo {
        let clamped = max(1, min(totalPages, page))
        if clamped - 1 < pageStartSurahs.count {
            let sid = pageStartSurahs[clamped - 1]
            if let found = surahById[sid] {
                return found
            }
        }
        return surahs.last(where: { $0.startPage <= clamped }) ?? surahs[0]
    }

    func surahHeaderTitle(forPage page: Int) -> String {
        let primary = surah(forPage: page)
        return "سورة \(primary.plainName)"
    }

    func juz(forPage page: Int) -> Int {
        let clamped = max(1, min(totalPages, page))
        return juzs.last(where: { $0.startPage <= clamped })?.id ?? 1
    }

    func juzName(forPage page: Int) -> String {
        let number = juz(forPage: page)
        let idx = max(0, min(Self.juzOrdinalNames.count - 1, number - 1))
        return "الجزء \(Self.juzOrdinalNames[idx])"
    }

    func hizbQuarter(onPage page: Int) -> HizbQuarter? {
        hizbByPage[page]
    }

    func currentHizbNumber(forPage page: Int) -> Int {
        let clamped = max(1, min(totalPages, page))
        return hizbQuarters.last(where: { $0.page <= clamped })?.hizb ?? 1
    }

    func hizbMarkerText(for quarter: HizbQuarter) -> (title: String, subtitle: String) {
        switch quarter.quarter {
        case 0:
            return ("الحزب", quarter.hizb.arabicDigits)
        case 1:
            return ("ربع", "الحزب \(quarter.hizb.arabicDigits)")
        case 2:
            return ("نصف", "الحزب \(quarter.hizb.arabicDigits)")
        case 3:
            return ("ثلاثة أرباع", "الحزب \(quarter.hizb.arabicDigits)")
        default:
            return ("الحزب", quarter.hizb.arabicDigits)
        }
    }
}
