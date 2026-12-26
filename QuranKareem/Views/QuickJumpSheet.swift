import SwiftUI

/// Quick Page Jump (الانتقال السريع إلى صفحة) with numeric entry, bookmark shortcut, and 30-Juz grid.
struct QuickJumpSheet: View {
    let currentPage: Int
    let bookmarkedPage: Int?
    let onSelectPage: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var pageInput: String = ""
    @FocusState private var isInputFocused: Bool

    private let meta = QuranMetadata.shared
    private let columns = [
        GridItem(.adaptive(minimum: 74, maximum: 110), spacing: 10)
    ]

    private var parsedPage: Int? {
        let normalized = normalizeDigits(pageInput.trimmingCharacters(in: .whitespaces))
        guard let num = Int(normalized), (1...MushafStore.totalPages).contains(num) else {
            return nil
        }
        return num
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MushafTheme.darkBlue.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Direct page number jump box
                        VStack(alignment: .leading, spacing: 10) {
                            Text("أدخل رقم الصفحة (١ - ٦٠٤)")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(MushafTheme.skyBlue)

                            HStack(spacing: 10) {
                                TextField("مثال: ٢٩٣", text: $pageInput)
                                    .keyboardType(.numberPad)
                                    .focused($isInputFocused)
                                    .font(.system(size: 20, weight: .bold, design: .serif))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(MushafTheme.royalBlue)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .strokeBorder(MushafTheme.accentBlue.opacity(0.6), lineWidth: 1)
                                            )
                                    )

                                Button {
                                    if let page = parsedPage {
                                        onSelectPage(page)
                                    }
                                } label: {
                                    Text("انتقال")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(MushafTheme.darkBlue)
                                        .padding(.horizontal, 22)
                                        .padding(.vertical, 13)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(parsedPage != nil ? MushafTheme.skyBlue : MushafTheme.skyBlue.opacity(0.35))
                                        )
                                }
                                .disabled(parsedPage == nil)
                            }
                        }

                        // Saved Bookmark Shortcut
                        if let saved = bookmarkedPage {
                            Button {
                                onSelectPage(saved)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "bookmark.fill")
                                        .font(.system(size: 18))
                                        .foregroundColor(MushafTheme.darkBlue)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("الانتقال إلى العلامة المرجعية")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(MushafTheme.darkBlue)
                                        Text("\(meta.surahHeaderTitle(forPage: saved)) • صفحة \(saved.arabicDigits)")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(MushafTheme.darkBlue.opacity(0.8))
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.left")
                                        .foregroundColor(MushafTheme.darkBlue)
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(MushafTheme.bookmarkGold)
                                )
                            }
                        }

                        // 30 Juz quick jump grid
                        VStack(alignment: .leading, spacing: 12) {
                            Text("الانتقال حسب الجزء")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(MushafTheme.skyBlue)

                            LazyVGrid(columns: columns, spacing: 10) {
                                ForEach(meta.juzs) { juz in
                                    let isCurrentJuz = meta.juz(forPage: currentPage) == juz.id
                                    Button {
                                        onSelectPage(juz.startPage)
                                    } label: {
                                        VStack(spacing: 3) {
                                            Text("جزء \(juz.id.arabicDigits)")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(isCurrentJuz ? MushafTheme.darkBlue : .white)
                                            Text("ص \(juz.startPage.arabicDigits)")
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundColor(isCurrentJuz ? MushafTheme.darkBlue.opacity(0.8) : MushafTheme.skyBlue)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(isCurrentJuz ? MushafTheme.skyBlue : MushafTheme.royalBlue)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .strokeBorder(MushafTheme.accentBlue.opacity(0.4), lineWidth: 1)
                                                )
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("الانتقال السريع")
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
            .onAppear {
                pageInput = String(currentPage)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func normalizeDigits(_ input: String) -> String {
        let map: [Character: Character] = [
            "٠": "0", "١": "1", "٢": "2", "٣": "3", "٤": "4",
            "٥": "5", "٦": "6", "٧": "7", "٨": "8", "٩": "9"
        ]
        return String(input.map { map[$0] ?? $0 })
    }
}
