import SwiftUI

// MARK: - Eight-Point Islamic Star (Rub al-Hizb geometry)

struct EightPointStar: Shape {
    var innerRatio: CGFloat = 0.68

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = min(rect.width, rect.height) / 2
        let innerR = outerR * innerRatio
        let vertices = 16

        for i in 0..<vertices {
            let angle = CGFloat(i) * .pi / 8.0 - .pi / 2.0
            let radius = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Corner Rosette Ornament

struct CornerRosette: View {
    var size: CGFloat = 22

    var body: some View {
        ZStack {
            EightPointStar(innerRatio: 0.66)
                .fill(MushafTheme.darkBlue)
                .frame(width: size, height: size)
            EightPointStar(innerRatio: 0.66)
                .stroke(MushafTheme.ornamentGold, lineWidth: max(1, size * 0.06))
                .frame(width: size, height: size)
            Circle()
                .fill(MushafTheme.accentBlue)
                .frame(width: size * 0.34, height: size * 0.34)
            Circle()
                .stroke(Color.white.opacity(0.85), lineWidth: 0.8)
                .frame(width: size * 0.34, height: size * 0.34)
        }
    }
}

// MARK: - Classic Blue Madina Mushaf Frame Background

struct MushafFrameBackground: View {
    let isOpeningPage: Bool
    let isSpreadHalf: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let outerMargin: CGFloat = isSpreadHalf ? max(6, min(14, w * 0.02)) : max(8, min(18, w * 0.022))
            let midMargin = outerMargin + (isOpeningPage ? 8 : 5.5)
            let innerMargin = midMargin + (isOpeningPage ? 6.5 : 4.5)
            let rosetteSize: CGFloat = isOpeningPage ? 26 : 19

            ZStack {
                // Edge-to-edge soft Mushaf paper base
                (isOpeningPage ? MushafTheme.openingPaper : MushafTheme.mushafPaper)

                // Subtle turquoise wash band around outer perimeter
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(MushafTheme.paleBlue.opacity(0.85), lineWidth: outerMargin * 1.45)

                // Outer deep navy double border
                RoundedRectangle(cornerRadius: 5)
                    .strokeBorder(MushafTheme.darkBlue, lineWidth: isOpeningPage ? 3.2 : 2.3)
                    .padding(outerMargin)

                // Middle turquoise / light blue ornamental band
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(
                        LinearGradient(
                            colors: [MushafTheme.accentBlue, MushafTheme.skyBlue, MushafTheme.accentBlue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isOpeningPage ? 5.5 : 3.6
                    )
                    .padding(midMargin)

                // Delicate inner gold/navy hairline
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(isOpeningPage ? MushafTheme.ornamentGold : MushafTheme.darkBlue.opacity(0.75), lineWidth: isOpeningPage ? 1.8 : 1.1)
                    .padding(innerMargin)

                // Extra inner turquoise hairline for classic opening pages 1 & 2
                if isOpeningPage {
                    RoundedRectangle(cornerRadius: 2)
                        .strokeBorder(MushafTheme.accentBlue.opacity(0.6), lineWidth: 1.0)
                        .padding(innerMargin + 5)

                    // Subtle arched ornamental diamond along top & bottom frame center
                    topBottomCrest(width: w, y: innerMargin + 2)
                    topBottomCrest(width: w, y: h - innerMargin - 2)
                }

                // Four geometric Islamic corner rosettes
                CornerRosette(size: rosetteSize)
                    .position(x: midMargin + 2, y: midMargin + 2)
                CornerRosette(size: rosetteSize)
                    .position(x: w - midMargin - 2, y: midMargin + 2)
                CornerRosette(size: rosetteSize)
                    .position(x: midMargin + 2, y: h - midMargin - 2)
                CornerRosette(size: rosetteSize)
                    .position(x: w - midMargin - 2, y: h - midMargin - 2)
            }
        }
    }

    private func topBottomCrest(width: CGFloat, y: CGFloat) -> some View {
        ZStack {
            Rectangle()
                .fill(MushafTheme.ornamentGold)
                .frame(width: 10, height: 10)
                .rotationEffect(.degrees(45))
            Circle()
                .fill(MushafTheme.darkBlue)
                .frame(width: 4, height: 4)
        }
        .position(x: width / 2, y: y)
    }
}

// MARK: - Top Header Cartouche (Surah / Juz)

struct MushafHeaderCartouche: View {
    let text: String
    var fontSize: CGFloat = 15

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(MushafTheme.ornamentGold)
                .frame(width: 5, height: 5)
            Text(text)
                .font(.system(size: fontSize, weight: .bold, design: .serif))
                .foregroundColor(MushafTheme.darkBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Circle()
                .fill(MushafTheme.ornamentGold)
                .frame(width: 5, height: 5)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(
            ZStack {
                Capsule()
                    .fill(MushafTheme.paleBlue.opacity(0.72))
                Capsule()
                    .strokeBorder(MushafTheme.accentBlue, lineWidth: 1.2)
                Capsule()
                    .strokeBorder(MushafTheme.darkBlue.opacity(0.45), lineWidth: 0.7)
                    .padding(2)
            }
        )
    }
}

// MARK: - Side Margin Hizb / Quarter Rosette

struct HizbQuarterBadge: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                EightPointStar(innerRatio: 0.72)
                    .fill(MushafTheme.darkBlue)
                    .frame(width: 24, height: 24)
                EightPointStar(innerRatio: 0.72)
                    .stroke(MushafTheme.accentBlue, lineWidth: 1.2)
                    .frame(width: 24, height: 24)
                Circle()
                    .fill(MushafTheme.ornamentGold)
                    .frame(width: 6, height: 6)
            }

            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(MushafTheme.darkBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(subtitle)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(MushafTheme.royalBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(MushafTheme.mushafPaper.opacity(0.95))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(MushafTheme.accentBlue.opacity(0.85), lineWidth: 1.1)
                )
                .shadow(color: MushafTheme.darkBlue.opacity(0.10), radius: 3, x: 0, y: 1)
        )
    }
}

// MARK: - Bottom Page Number Medallion

struct PageNumberMedallion: View {
    let page: Int

    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.clear, MushafTheme.accentBlue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 34, height: 1.2)

            ZStack {
                Capsule()
                    .fill(MushafTheme.darkBlue)
                    .frame(minWidth: 50, maxWidth: 66, minHeight: 24, maxHeight: 26)
                Capsule()
                    .strokeBorder(MushafTheme.skyBlue, lineWidth: 1.2)
                    .frame(minWidth: 50, maxWidth: 66, minHeight: 24, maxHeight: 26)
                Text(page.arabicDigits)
                    .font(.system(size: 14, weight: .bold, design: .serif))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
            }

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [MushafTheme.accentBlue, Color.clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 34, height: 1.2)
        }
    }
}
