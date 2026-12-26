import SwiftUI

/// RTL Surah Index (فهرس السور) jumping directly to each Surah's starting page.
struct SurahIndexSheet: View {
    let currentPage: Int
    let bookmarkedPage: Int?
    let onSelectPage: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private let meta = QuranMetadata.shared

    private var activeSurahId: Int {
        meta.surah(forPage: currentPage).id
    }

    private var bookmarkedSurahId: Int? {
        guard let bm = bookmarkedPage else { return nil }
        return meta.surah(forPage: bm).id
    }

    private var filteredSurahs: [SurahInfo] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return meta.surahs }

        return meta.surahs.filter { surah in
            surah.plainName.localizedCaseInsensitiveContains(query) ||
            surah.name.localizedCaseInsensitiveContains(query) ||
            surah.englishName.localizedCaseInsensitiveContains(query) ||
            String(surah.id) == query ||
            surah.id.arabicDigits == query
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MushafTheme.darkBlue.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Search bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(MushafTheme.skyBlue)
                        TextField("ابحث باسم السورة أو رقمها…", text: $searchText)
                            .foregroundColor(.white)
                            .tint(MushafTheme.accentBlue)
                            .submitLabel(.search)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(MushafTheme.skyBlue.opacity(0.8))
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(MushafTheme.royalBlue)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(MushafTheme.accentBlue.opacity(0.4), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 10)

                    // Surah list
                    List(filteredSurahs) { surah in
                        Button {
                            onSelectPage(surah.startPage)
                        } label: {
                            surahRow(surah)
                        }
                        .listRowBackground(
                            surah.id == activeSurahId
                                ? MushafTheme.royalBlue
                                : MushafTheme.darkBlue
                        )
                        .listRowSeparatorTint(MushafTheme.accentBlue.opacity(0.22))
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("فهرس السور")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(MushafTheme.darkBlue, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") {
                        dismiss()
                    }
                    .foregroundColor(MushafTheme.skyBlue)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func surahRow(_ surah: SurahInfo) -> some View {
        HStack(spacing: 14) {
            // Ornamental 8-point star number badge
            ZStack {
                EightPointStar(innerRatio: 0.70)
                    .stroke(MushafTheme.accentBlue, lineWidth: 1.5)
                    .frame(width: 40, height: 40)
                Text(surah.id.arabicDigits)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(MushafTheme.skyBlue)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("سورة \(surah.plainName)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundColor(.white)

                    if bookmarkedSurahId == surah.id {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 12))
                            .foregroundColor(MushafTheme.bookmarkGold)
                    }
                }

                Text("\(surah.revelationType) • \(surah.ayahCount.arabicDigits) آية")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(MushafTheme.skyBlue.opacity(0.85))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("ص \(surah.startPage.arabicDigits)")
                    .font(.system(size: 14, weight: .bold, design: .serif))
                    .foregroundColor(MushafTheme.darkBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(surah.id == activeSurahId ? MushafTheme.bookmarkGold : MushafTheme.skyBlue)
                    )
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
