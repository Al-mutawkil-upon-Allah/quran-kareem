import SwiftUI

/// Full-screen edge-to-edge Madina Mushaf reader.
/// - iPad Landscape: Authentic 2-page open Mushaf spread (odd page right, even page left, RTL)
/// - iPad Portrait & iPhone: Single full-screen page edge-to-edge (RTL)
/// - Single tap toggles the minimal translucent dark-blue control overlay.
struct MushafReaderView: View {
    @ObservedObject var store: MushafStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var showControls = false
    @State private var showSurahIndex = false
    @State private var showQuickJump = false
    @State private var selectedSpread: Int = 1
    @State private var sliderPage: Double = 1

    private let meta = QuranMetadata.shared
    private var totalSpreads: Int { MushafStore.totalPages / 2 } // 302 exact spreads

    var body: some View {
        GeometryReader { geo in
            let isSpreadMode = (horizontalSizeClass == .regular) && (geo.size.width > geo.size.height)

            ZStack {
                // Edge-to-edge Mushaf paper base (no black bars or side margins)
                MushafTheme.mushafPaper
                    .ignoresSafeArea()

                if isSpreadMode {
                    spreadPager
                        .ignoresSafeArea()
                } else {
                    singlePager
                        .ignoresSafeArea()
                }

                // Auto-hiding minimal dark-blue controls overlay
                if showControls {
                    controlsOverlay(isSpreadMode: isSpreadMode, topInset: geo.safeAreaInsets.top, bottomInset: geo.safeAreaInsets.bottom)
                        .transition(.opacity)
                }
            }
            .onAppear {
                selectedSpread = spreadIndex(for: store.currentPage)
                sliderPage = Double(store.currentPage)
            }
            .onChange(of: store.currentPage) { newPage in
                let targetSpread = spreadIndex(for: newPage)
                if selectedSpread != targetSpread {
                    selectedSpread = targetSpread
                }
                if Int(sliderPage) != newPage {
                    sliderPage = Double(newPage)
                }
            }
            .onChange(of: isSpreadMode) { enteringSpread in
                if enteringSpread {
                    selectedSpread = spreadIndex(for: store.currentPage)
                }
            }
            .onChange(of: selectedSpread) { newSpread in
                guard isSpreadMode else { return }
                let rightPage = rightPage(forSpread: newSpread)
                let leftPage = leftPage(forSpread: newSpread)
                if store.currentPage != rightPage && store.currentPage != leftPage {
                    store.jump(to: rightPage)
                }
            }
        }
        .ignoresSafeArea()
        .statusBarHidden(!showControls)
        .sheet(isPresented: $showSurahIndex) {
            SurahIndexSheet(
                currentPage: store.currentPage,
                bookmarkedPage: store.bookmarkedPage
            ) { page in
                jumpAndHideSheet(to: page)
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .sheet(isPresented: $showQuickJump) {
            QuickJumpSheet(
                currentPage: store.currentPage,
                bookmarkedPage: store.bookmarkedPage
            ) { page in
                jumpAndHideSheet(to: page)
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
    }

    // MARK: - Single Page RTL Pager (Portrait & iPhone)

    private var singlePager: some View {
        TabView(selection: Binding(
            get: { store.currentPage },
            set: { store.jump(to: $0) }
        )) {
            ForEach(1...MushafStore.totalPages, id: \.self) { page in
                MushafPageView(
                    page: page,
                    isBookmarked: store.isBookmarked(page),
                    isSpreadHalf: false,
                    onTap: toggleControls
                )
                .tag(page)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Two-Page Open Spread RTL Pager (iPad Landscape)

    private var spreadPager: some View {
        TabView(selection: $selectedSpread) {
            ForEach(1...totalSpreads, id: \.self) { spread in
                let rPage = rightPage(forSpread: spread)
                let lPage = leftPage(forSpread: spread)

                // In RTL HStack: first item sits on the RIGHT (odd page), second on the LEFT (even page).
                ZStack {
                    HStack(spacing: 0) {
                        MushafPageView(
                            page: rPage,
                            isBookmarked: store.isBookmarked(rPage),
                            isSpreadHalf: true,
                            onTap: toggleControls
                        )
                        MushafPageView(
                            page: lPage,
                            isBookmarked: store.isBookmarked(lPage),
                            isSpreadHalf: true,
                            onTap: toggleControls
                        )
                    }

                    // Subtle central Mushaf binding crease shadow
                    LinearGradient(
                        colors: [
                            MushafTheme.darkBlue.opacity(0.0),
                            MushafTheme.darkBlue.opacity(0.14),
                            MushafTheme.darkBlue.opacity(0.22),
                            MushafTheme.darkBlue.opacity(0.14),
                            MushafTheme.darkBlue.opacity(0.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 20)
                    .allowsHitTesting(false)
                }
                .tag(spread)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Translucent Dark-Blue Controls Overlay

    private func controlsOverlay(isSpreadMode: Bool, topInset: CGFloat, bottomInset: CGFloat) -> some View {
        let isCurrentBookmarked: Bool = {
            if isSpreadMode {
                let s = spreadIndex(for: store.currentPage)
                return store.spreadContainsBookmark(rightPage: rightPage(forSpread: s), leftPage: leftPage(forSpread: s))
            }
            return store.isBookmarked(store.currentPage)
        }()

        let bookmarkOnOtherPage: Int? = {
            guard let saved = store.bookmarkedPage else { return nil }
            if isSpreadMode {
                let s = spreadIndex(for: store.currentPage)
                let r = rightPage(forSpread: s)
                let l = leftPage(forSpread: s)
                return (saved == r || saved == l) ? nil : saved
            }
            return saved == store.currentPage ? nil : saved
        }()

        return VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("القرآن الكريم")
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                    Text("\(meta.surahHeaderTitle(forPage: store.currentPage)) • \(meta.juzName(forPage: store.currentPage))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(MushafTheme.skyBlue)
                        .lineLimit(1)
                }

                Spacer()

                // Go-to-bookmark shortcut when bookmark is saved on another page
                if let saved = bookmarkOnOtherPage {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            store.goToBookmark()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "bookmark.fill")
                                .font(.system(size: 12))
                            Text("ص \(saved.arabicDigits)")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(MushafTheme.darkBlue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(MushafTheme.bookmarkGold))
                    }
                    .accessibilityLabel("الانتقال إلى العلامة المرجعية")
                }

                // Single persistent bookmark toggle button
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        if isSpreadMode, let saved = store.bookmarkedPage {
                            let s = spreadIndex(for: store.currentPage)
                            let r = rightPage(forSpread: s)
                            let l = leftPage(forSpread: s)
                            if saved == r || saved == l {
                                store.toggleBookmark(for: saved)
                                return
                            }
                        }
                        store.toggleBookmark(for: store.currentPage)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isCurrentBookmarked ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 16, weight: .semibold))
                        Text(isCurrentBookmarked ? "تم الحفظ" : "علامة مرجعية")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(isCurrentBookmarked ? MushafTheme.bookmarkGold : .white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(isCurrentBookmarked ? MushafTheme.royalBlue : Color.white.opacity(0.14))
                            .overlay(
                                Capsule().strokeBorder(
                                    isCurrentBookmarked ? MushafTheme.bookmarkGold.opacity(0.85) : MushafTheme.accentBlue.opacity(0.6),
                                    lineWidth: 1
                                )
                            )
                    )
                }
                .accessibilityLabel("حفظ علامة مرجعية")
            }
            .padding(.horizontal, 20)
            .padding(.top, max(14, topInset + 8))
            .padding(.bottom, 14)
            .background(
                MushafTheme.darkBlue.opacity(0.95)
                    .overlay(
                        Rectangle()
                            .fill(MushafTheme.accentBlue.opacity(0.45))
                            .frame(height: 1),
                        alignment: .bottom
                    )
                    .shadow(color: MushafTheme.darkBlue.opacity(0.35), radius: 8, y: 3)
            )

            Spacer()

            // Bottom bar
            VStack(spacing: 10) {
                // Smooth RTL Page Slider
                HStack(spacing: 12) {
                    Text(1.arabicDigits)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(MushafTheme.skyBlue)
                        .frame(width: 24)

                    Slider(
                        value: $sliderPage,
                        in: 1...Double(MushafStore.totalPages),
                        step: 1,
                        onEditingChanged: { editing in
                            if !editing {
                                store.jump(to: Int(sliderPage.rounded()))
                            }
                        }
                    )
                    .tint(MushafTheme.accentBlue)

                    Text(MushafStore.totalPages.arabicDigits)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(MushafTheme.skyBlue)
                        .frame(width: 30)
                }

                // Primary Actions ONLY: Surah Index & Quick Page Jump
                HStack(spacing: 14) {
                    Button {
                        showSurahIndex = true
                    } label: {
                        Label("فهرس السور", systemImage: "list.bullet.rectangle")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(MushafTheme.royalBlue)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(MushafTheme.accentBlue.opacity(0.55), lineWidth: 1)
                                    )
                            )
                    }

                    Button {
                        showQuickJump = true
                    } label: {
                        Label(
                            isSpreadMode ? spreadRangeLabel : "صفحة \(store.currentPage.arabicDigits) / \(MushafStore.totalPages.arabicDigits)",
                            systemImage: "number.square"
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(MushafTheme.darkBlue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(MushafTheme.skyBlue)
                        )
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, max(16, bottomInset + 10))
            .background(
                MushafTheme.darkBlue.opacity(0.95)
                    .overlay(
                        Rectangle()
                            .fill(MushafTheme.accentBlue.opacity(0.45))
                            .frame(height: 1),
                        alignment: .top
                    )
                    .shadow(color: MushafTheme.darkBlue.opacity(0.35), radius: 8, y: -3)
            )
        }
        .ignoresSafeArea()
    }

    // MARK: - Helpers

    private var spreadRangeLabel: String {
        let s = spreadIndex(for: store.currentPage)
        let r = rightPage(forSpread: s)
        let l = leftPage(forSpread: s)
        return "ص \(r.arabicDigits) - \(l.arabicDigits) / \(MushafStore.totalPages.arabicDigits)"
    }

    private func spreadIndex(for page: Int) -> Int {
        max(1, min(totalSpreads, ((page - 1) / 2) + 1))
    }

    private func rightPage(forSpread spread: Int) -> Int {
        spread * 2 - 1
    }

    private func leftPage(forSpread spread: Int) -> Int {
        min(MushafStore.totalPages, spread * 2)
    }

    private func toggleControls() {
        withAnimation(.easeInOut(duration: 0.22)) {
            showControls.toggle()
        }
    }

    private func jumpAndHideSheet(to page: Int) {
        store.jump(to: page)
        selectedSpread = spreadIndex(for: page)
        sliderPage = Double(page)
        showSurahIndex = false
        showQuickJump = false
        withAnimation(.easeInOut(duration: 0.2)) {
            showControls = false
        }
    }
}
