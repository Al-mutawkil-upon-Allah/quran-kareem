import SwiftUI
import UIKit

/// Renders a single Blue Large-Print Madina Mushaf page with:
/// - Ornamental turquoise/blue geometric border filling its bounds edge-to-edge
/// - Header showing Surah name & Juz name
/// - Side Hizb / Quarter marker medallion on the outer margin
/// - Subtle silk Bookmark ribbon when this page is bookmarked
/// - High-resolution cached Mushaf PNG page with gentle pinch-to-zoom support
/// - Bottom centered page number medallion
struct MushafPageView: View {
    let page: Int
    let isBookmarked: Bool
    let isSpreadHalf: Bool
    let onTap: () -> Void

    @State private var image: UIImage?
    @State private var isLoading: Bool = false
    @State private var didFail: Bool = false
    @State private var reloadTrigger: Int = 0

    @State private var zoomScale: CGFloat = 1.0
    @State private var lastZoomScale: CGFloat = 1.0

    private let meta = QuranMetadata.shared
    private var isOpeningPage: Bool { page == 1 || page == 2 }
    private var isOddPage: Bool { page % 2 == 1 }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let framePad: CGFloat = isSpreadHalf ? max(18, min(30, w * 0.042)) : max(22, min(36, w * 0.042))
            let topPad: CGFloat = isSpreadHalf ? max(22, min(32, h * 0.032)) : max(26, min(42, h * 0.036))
            let bottomPad: CGFloat = isSpreadHalf ? max(18, min(26, h * 0.025)) : max(20, min(32, h * 0.026))
            let headerFont: CGFloat = w > 620 ? 18 : (w > 460 ? 15 : 13)
            let hizbQuarter = meta.hizbQuarter(onPage: page)

            ZStack {
                // Full edge-to-edge classic blue ornamental frame
                MushafFrameBackground(isOpeningPage: isOpeningPage, isSpreadHalf: isSpreadHalf)

                // Content inside the ornamental frame
                VStack(spacing: isOpeningPage ? 10 : 6) {
                    // Header: Surah Name (right / RTL leading) & Juz Name (left / RTL trailing)
                    HStack(spacing: 8) {
                        MushafHeaderCartouche(text: meta.surahHeaderTitle(forPage: page), fontSize: headerFont)
                        Spacer(minLength: 8)
                        MushafHeaderCartouche(text: meta.juzName(forPage: page), fontSize: headerFont)
                    }
                    .padding(.horizontal, 6)

                    // Thin ornamental divider beneath header
                    HStack(spacing: 6) {
                        Rectangle()
                            .fill(MushafTheme.accentBlue.opacity(0.55))
                            .frame(height: 1)
                        Image(systemName: "sparkle")
                            .font(.system(size: 8))
                            .foregroundColor(MushafTheme.ornamentGold)
                        Rectangle()
                            .fill(MushafTheme.accentBlue.opacity(0.55))
                            .frame(height: 1)
                    }
                    .padding(.horizontal, 10)

                    // Main Calligraphy Page Image Area
                    ZStack {
                        if let image {
                            Image(uiImage: image)
                                .resizable()
                                .interpolation(.high)
                                .antialiased(true)
                                .aspectRatio(contentMode: .fit)
                                .padding(.horizontal, isOpeningPage ? max(22, w * 0.07) : max(4, w * 0.012))
                                .padding(.vertical, isOpeningPage ? max(16, h * 0.04) : 2)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .scaleEffect(zoomScale)
                                .gesture(
                                    MagnificationGesture()
                                        .onChanged { value in
                                            let next = lastZoomScale * value
                                            zoomScale = min(max(next, 1.0), 3.0)
                                        }
                                        .onEnded { _ in
                                            if zoomScale < 1.08 {
                                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                                    zoomScale = 1.0
                                                }
                                            }
                                            lastZoomScale = zoomScale
                                        },
                                    including: zoomScale > 1.0 ? .all : .gesture
                                )
                                .onTapGesture(count: 2) {
                                    withAnimation(.easeInOut(duration: 0.22)) {
                                        zoomScale = zoomScale > 1.2 ? 1.0 : 1.75
                                        lastZoomScale = zoomScale
                                    }
                                }
                        } else if didFail {
                            offlineFallbackView
                        } else {
                            loadingView
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()

                    // Footer: Bottom centered page number medallion
                    PageNumberMedallion(page: page)
                        .padding(.top, 2)
                }
                .padding(.leading, framePad)
                .padding(.trailing, framePad)
                .padding(.top, topPad)
                .padding(.bottom, bottomPad)

                // Outer margin Hizb / Quarter marker (matching printed Mushaf margins)
                if let hq = hizbQuarter {
                    let labels = meta.hizbMarkerText(for: hq)
                    HStack {
                        if !isOddPage {
                            // Even (left) page -> badge on left outer margin
                            Spacer()
                            HizbQuarterBadge(title: labels.title, subtitle: labels.subtitle)
                                .padding(.trailing, max(4, framePad * 0.16))
                        } else {
                            // Odd (right) page -> badge on right outer margin
                            HizbQuarterBadge(title: labels.title, subtitle: labels.subtitle)
                                .padding(.leading, max(4, framePad * 0.16))
                            Spacer()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .padding(.top, topPad + 64)
                    .allowsHitTesting(false)
                }

                // Subtle Silk Bookmark Ribbon peaking from top corner when bookmarked
                if isBookmarked {
                    VStack {
                        HStack {
                            Spacer()
                            bookmarkRibbon
                                .padding(.trailing, framePad + 14)
                        }
                        Spacer()
                    }
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
        }
        .onAppear {
            if let cached = MushafPageLoader.shared.cachedImage(for: page) {
                self.image = cached
                self.didFail = false
                self.isLoading = false
            }
        }
        .task(id: "\(page)-\(reloadTrigger)") {
            await fetchPageImage()
        }
    }

    private var bookmarkRibbon: some View {
        ZStack(alignment: .top) {
            BookmarkRibbonShape()
                .fill(
                    LinearGradient(
                        colors: [MushafTheme.bookmarkGold, MushafTheme.ornamentGold, MushafTheme.darkBlue],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 24, height: 54)
                .shadow(color: MushafTheme.darkBlue.opacity(0.32), radius: 4, x: 0, y: 2)

            Image(systemName: "star.fill")
                .font(.system(size: 8))
                .foregroundColor(.white.opacity(0.9))
                .padding(.top, 12)
        }
    }

    private var loadingView: some View {
        VStack(spacing: 14) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: MushafTheme.accentBlue))
                .scaleEffect(1.25)

            Text("جارٍ تحميل الصفحة \(page.arabicDigits)…")
                .font(.system(size: 16, weight: .medium, design: .serif))
                .foregroundColor(MushafTheme.darkBlue.opacity(0.75))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var offlineFallbackView: some View {
        VStack(spacing: 16) {
            ZStack {
                EightPointStar(innerRatio: 0.68)
                    .fill(MushafTheme.paleBlue)
                    .frame(width: 72, height: 72)
                Image(systemName: "wifi.slash")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(MushafTheme.darkBlue)
            }

            Text(meta.surahHeaderTitle(forPage: page))
                .font(.system(size: 22, weight: .bold, design: .serif))
                .foregroundColor(MushafTheme.darkBlue)

            Text("تعذّر تحميل صفحة المصحف \(page.arabicDigits)\nتحقّق من الاتصال بالإنترنت أو أضف الصور محلياً")
                .font(.system(size: 14))
                .foregroundColor(MushafTheme.royalBlue.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Button {
                didFail = false
                reloadTrigger += 1
            } label: {
                Label("إعادة المحاولة", systemImage: "arrow.clockwise")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(MushafTheme.darkBlue))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @MainActor
    private func fetchPageImage() async {
        if let cached = MushafPageLoader.shared.cachedImage(for: page) {
            self.image = cached
            self.didFail = false
            self.isLoading = false
            MushafPageLoader.shared.prefetch(around: page)
            return
        }

        isLoading = true
        didFail = false
        let loaded = await MushafPageLoader.shared.loadPage(page)
        guard !Task.isCancelled else { return }

        if let loaded {
            self.image = loaded
            self.didFail = false
            MushafPageLoader.shared.prefetch(around: page)
        } else {
            self.didFail = true
        }
        self.isLoading = false
    }
}

private struct BookmarkRibbonShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 12))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
