#!/usr/bin/env swift
// Generates the 1024x1024 opaque AppIcon.png on macOS using CoreText + Diwan Thuluth.
// Usage: swift scripts/generate_icon.swift [outputPath]

import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let sizeF = CGFloat(size)
let center = CGPoint(x: sizeF / 2, y: sizeF / 2)

let outputPath: String = {
    if CommandLine.arguments.count > 1 {
        return CommandLine.arguments[1]
    }
    return "QuranKareem/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
}()

func rgba(_ hex: UInt32, _ alpha: CGFloat = 1.0) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    return CGColor(srgbRed: r, green: g, blue: b, alpha: alpha)
}

func resolveThuluthFont(pointSize: CGFloat) -> (CTFont, String) {
    // 1. Optional custom font dropped into scripts/fonts/
    let customCandidates = [
        "scripts/fonts/Thuluth.ttf",
        "scripts/fonts/Thuluth.otf",
        "scripts/fonts/DiwanThuluth.ttf",
        "/System/Library/Fonts/Supplemental/Diwan Thuluth.ttf",
        "/Library/Fonts/Diwan Thuluth.ttf",
        "/System/Library/Fonts/Supplemental/DecoTypeNaskh.ttc"
    ]
    for path in customCandidates where FileManager.default.fileExists(atPath: path) {
        let url = URL(fileURLWithPath: path) as CFURL
        CTFontManagerRegisterFontsForURL(url, .process, nil)
        if let descs = CTFontManagerCreateFontDescriptorsFromURL(url) as? [CTFontDescriptor],
           let first = descs.first {
            let font = CTFontCreateWithFontDescriptor(first, pointSize, nil)
            let name = CTFontCopyPostScriptName(font) as String
            return (font, "\(name) (from \(path))")
        }
    }

    // 2. Named system fonts in priority order
    let fontNames = [
        "DiwanThuluth",
        "Diwan Thuluth",
        "DecoTypeNaskh",
        "Baghdad",
        "GeezaPro-Bold",
        "GeezaPro"
    ]
    for name in fontNames {
        if let nsFont = NSFont(name: name, size: pointSize) {
            return (nsFont as CTFont, name)
        }
    }

    let fallback = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, pointSize, nil)
    return (fallback, "HelveticaNeue-Bold (fallback)")
}

func eightPointStarPath(center: CGPoint, outerRadius: CGFloat, innerRadius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let points = 16
    for i in 0..<points {
        let angle = CGFloat(i) * .pi / 8.0 - .pi / 2.0
        let r = (i % 2 == 0) ? outerRadius : innerRadius
        let x = center.x + cos(angle) * r
        let y = center.y + sin(angle) * r
        if i == 0 {
            path.move(to: CGPoint(x: x, y: y))
        } else {
            path.addLine(to: CGPoint(x: x, y: y))
        }
    }
    path.closeSubpath()
    return path
}

func rotatedSquareFrame(center: CGPoint, halfSide: CGFloat, rotation: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let corners: [CGPoint] = [
        CGPoint(x: -halfSide, y: -halfSide),
        CGPoint(x: halfSide, y: -halfSide),
        CGPoint(x: halfSide, y: halfSide),
        CGPoint(x: -halfSide, y: halfSide)
    ]
    for (i, c) in corners.enumerated() {
        let rx = c.x * cos(rotation) - c.y * sin(rotation) + center.x
        let ry = c.x * sin(rotation) + c.y * cos(rotation) + center.y
        if i == 0 {
            path.move(to: CGPoint(x: rx, y: ry))
        } else {
            path.addLine(to: CGPoint(x: rx, y: ry))
        }
    }
    path.closeSubpath()
    return path
}

func drawArabicLineMaskedWithGradient(
    text: String,
    font: CTFont,
    centerY: CGFloat,
    in ctx: CGContext,
    topColor: CGColor,
    bottomColor: CGColor
) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.baseWritingDirection = .rightToLeft
    paragraph.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): rgba(0xFFFFFF),
        .paragraphStyle: paragraph
    ]
    let attrString = NSAttributedString(string: text, attributes: attrs)
    let line = CTLineCreateWithAttributedString(attrString)
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)

    let drawX = center.x - bounds.midX
    let drawY = centerY - bounds.midY

    // Render soft drop shadow first
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: rgba(0x020A14, 0.72))
    ctx.textPosition = CGPoint(x: drawX, y: drawY)
    CTLineDraw(line, ctx)
    ctx.restoreGState()

    // Render alpha mask of text so we can fill with smooth vertical gradient
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let maskCtx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return }

    maskCtx.textPosition = CGPoint(x: drawX, y: drawY)
    CTLineDraw(line, maskCtx)
    guard let textImage = maskCtx.makeImage() else { return }

    let fullRect = CGRect(x: 0, y: 0, width: sizeF, height: sizeF)
    ctx.saveGState()
    ctx.clip(to: fullRect, mask: textImage)
    if let grad = CGGradient(
        colorsSpace: colorSpace,
        colors: [bottomColor, topColor] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.drawLinearGradient(
            grad,
            start: CGPoint(x: center.x, y: drawY + bounds.minY - 8),
            end: CGPoint(x: center.x, y: drawY + bounds.maxY + 8),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }
    ctx.restoreGState()
}

let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
) else {
    fputs("Failed to create CGContext\n", stderr)
    exit(1)
}

ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high

// 1. Rich Dark Blue Background (#0B2545 radial depth)
let fullRect = CGRect(x: 0, y: 0, width: sizeF, height: sizeF)
ctx.setFillColor(rgba(0x0B2545))
ctx.fill(fullRect)

if let bgGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgba(0x143D6B), rgba(0x0B2545), rgba(0x061529)] as CFArray,
    locations: [0.0, 0.58, 1.0]
) {
    ctx.drawRadialGradient(
        bgGrad,
        startCenter: CGPoint(x: center.x, y: center.y + 40),
        startRadius: 20,
        endCenter: center,
        endRadius: 720,
        options: [.drawsAfterEndLocation]
    )
}

// 2. Subtle Islamic Geometric 8-Point Star Lattice Watermark
ctx.saveGState()
ctx.setStrokeColor(rgba(0x5FA8D3, 0.08))
ctx.setLineWidth(2.0)
let tileStep: CGFloat = 128
var row = 0
var y: CGFloat = -tileStep
while y <= sizeF + tileStep {
    var x: CGFloat = (row % 2 == 0) ? 0 : tileStep / 2
    while x <= sizeF + tileStep {
        let star = eightPointStarPath(center: CGPoint(x: x, y: y), outerRadius: 42, innerRadius: 29)
        ctx.addPath(star)
        ctx.strokePath()
        x += tileStep
    }
    y += tileStep * 0.72
    row += 1
}
ctx.restoreGState()

// 3. Outer & Inner Geometric Islamic Border
let outerInset: CGFloat = 58
let outerRect = fullRect.insetBy(dx: outerInset, dy: outerInset)
ctx.saveGState()
ctx.setStrokeColor(rgba(0x5FA8D3, 0.65))
ctx.setLineWidth(7)
ctx.stroke(outerRect)

ctx.setStrokeColor(rgba(0xD4AF6A, 0.78))
ctx.setLineWidth(3)
ctx.stroke(fullRect.insetBy(dx: 78, dy: 78))

ctx.setStrokeColor(rgba(0x5FA8D3, 0.35))
ctx.setLineWidth(2)
ctx.stroke(fullRect.insetBy(dx: 96, dy: 96))
ctx.restoreGState()

// Corner 8-point rosette medallions
let cornerOffset: CGFloat = 88
let corners: [CGPoint] = [
    CGPoint(x: cornerOffset, y: cornerOffset),
    CGPoint(x: sizeF - cornerOffset, y: cornerOffset),
    CGPoint(x: cornerOffset, y: sizeF - cornerOffset),
    CGPoint(x: sizeF - cornerOffset, y: sizeF - cornerOffset)
]
for pt in corners {
    ctx.saveGState()
    ctx.setFillColor(rgba(0x0B2545))
    let bgStar = eightPointStarPath(center: pt, outerRadius: 34, innerRadius: 22)
    ctx.addPath(bgStar)
    ctx.fillPath()

    ctx.setStrokeColor(rgba(0xD4AF6A, 0.90))
    ctx.setLineWidth(3)
    ctx.addPath(bgStar)
    ctx.strokePath()

    ctx.setFillColor(rgba(0x5FA8D3, 0.90))
    ctx.fillEllipse(in: CGRect(x: pt.x - 8, y: pt.y - 8, width: 16, height: 16))
    ctx.restoreGState()
}

// 4. Central Subtle Octagonal Islamic Medallion (Rub al-Hizb)
ctx.saveGState()
let sq1 = rotatedSquareFrame(center: center, halfSide: 280, rotation: 0)
let sq2 = rotatedSquareFrame(center: center, halfSide: 280, rotation: .pi / 4)

ctx.setFillColor(rgba(0x0D2C52, 0.55))
ctx.addPath(sq1)
ctx.fillPath()
ctx.addPath(sq2)
ctx.fillPath()

ctx.setStrokeColor(rgba(0x5FA8D3, 0.42))
ctx.setLineWidth(4)
ctx.addPath(sq1)
ctx.strokePath()
ctx.addPath(sq2)
ctx.strokePath()

let innerSq1 = rotatedSquareFrame(center: center, halfSide: 262, rotation: 0)
let innerSq2 = rotatedSquareFrame(center: center, halfSide: 262, rotation: .pi / 4)
ctx.setStrokeColor(rgba(0xD4AF6A, 0.45))
ctx.setLineWidth(2)
ctx.addPath(innerSq1)
ctx.strokePath()
ctx.addPath(innerSq2)
ctx.strokePath()
ctx.restoreGState()

// Soft inner glow circle behind calligraphy
if let glow = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgba(0x5FA8D3, 0.16), rgba(0x5FA8D3, 0.0)] as CFArray,
    locations: [0.0, 1.0]
) {
    ctx.drawRadialGradient(
        glow,
        startCenter: center,
        startRadius: 20,
        endCenter: center,
        endRadius: 310,
        options: []
    )
}

// 5. Arabic Thuluth Calligraphy: "قرآن كريم"
let (fontLarge, usedFont) = resolveThuluthFont(pointSize: 220)
let (fontSub, _) = resolveThuluthFont(pointSize: 215)
print("Using font for AppIcon:", usedFont)

// Upper word: "قرآن" (bright light-blue-silver to crisp gold highlight)
drawArabicLineMaskedWithGradient(
    text: "قرآن",
    font: fontLarge,
    centerY: center.y + 112,
    in: ctx,
    topColor: rgba(0xE8F4FB),
    bottomColor: rgba(0x5FA8D3)
)

// Subtle ornamental diamond divider
ctx.saveGState()
let divY = center.y - 6
ctx.setStrokeColor(rgba(0xD4AF6A, 0.55))
ctx.setLineWidth(2.5)
ctx.move(to: CGPoint(x: center.x - 135, y: divY))
ctx.addLine(to: CGPoint(x: center.x - 24, y: divY))
ctx.move(to: CGPoint(x: center.x + 24, y: divY))
ctx.addLine(to: CGPoint(x: center.x + 135, y: divY))
ctx.strokePath()
let diamond = rotatedSquareFrame(center: CGPoint(x: center.x, y: divY), halfSide: 10, rotation: .pi / 4)
ctx.setFillColor(rgba(0xE5C67D, 0.95))
ctx.addPath(diamond)
ctx.fillPath()
ctx.restoreGState()

// Lower word: "كريم" (warm champagne gold)
drawArabicLineMaskedWithGradient(
    text: "كريم",
    font: fontSub,
    centerY: center.y - 122,
    in: ctx,
    topColor: rgba(0xF5E1A4),
    bottomColor: rgba(0xC9A45C)
)

// 6. Subtle top & bottom axis accents aligned with rotated square apexes
let apexOffset = CGFloat(280.0 * 2.0.squareRoot())
for ay in [center.y - apexOffset, center.y + apexOffset] {
    let accent = rotatedSquareFrame(center: CGPoint(x: center.x, y: ay), halfSide: 10, rotation: .pi / 4)
    ctx.setFillColor(rgba(0xD4AF6A, 0.90))
    ctx.addPath(accent)
    ctx.fillPath()
}

// Write PNG
guard let finalImage = ctx.makeImage() else {
    fputs("Failed to create final CGImage\n", stderr)
    exit(1)
}

let outURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)

guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fputs("Failed to create image destination\n", stderr)
    exit(1)
}
CGImageDestinationAddImage(dest, finalImage, nil)
guard CGImageDestinationFinalize(dest) else {
    fputs("Failed to write PNG to \(outputPath)\n", stderr)
    exit(1)
}

print("Generated opaque \(size)x\(size) AppIcon at \(outputPath)")
