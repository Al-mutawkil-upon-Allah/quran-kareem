import Foundation
import ImageIO
import UIKit

/// Loads and caches the 604 high-resolution transparent Madina Mushaf page PNGs.
/// Resolution order:
///   1. In-memory NSCache (downsampled safely for smooth Retina performance)
///   2. Bundled offline assets in `MushafPages/001.png` ... `604.png`
///   3. Persistent on-device cache in `Caches/MushafPages/`
///   4. Primary CDN (jsDelivr mirror of GovarJabbar/Quran-PNG) + GitHub raw fallback
final class MushafPageLoader {
    static let shared = MushafPageLoader()

    private let memoryCache = NSCache<NSNumber, UIImage>()
    private let cacheDirectory: URL
    private let session: URLSession
    private let lock = NSLock()
    private var inFlight: [Int: Task<UIImage?, Never>] = [:]

    /// High-resolution max pixel dimension for downsampling into RAM while preserving original PNG bytes on disk.
    private let maxDisplayPixelSize: CGFloat

    private init() {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        self.cacheDirectory = caches.appendingPathComponent("MushafPages", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)

        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .returnCacheDataElseLoad
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 45
        self.session = URLSession(configuration: config)

        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        self.maxDisplayPixelSize = isPad ? 2200 : 1650

        memoryCache.countLimit = 10
        memoryCache.totalCostLimit = isPad ? 160 * 1024 * 1024 : 96 * 1024 * 1024
    }

    private func fileName(for page: Int) -> String {
        String(format: "%03d", page)
    }

    private func diskURL(for page: Int) -> URL {
        cacheDirectory.appendingPathComponent("\(fileName(for: page)).png")
    }

    private func bundledURL(for page: Int) -> URL? {
        let name = fileName(for: page)
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "MushafPages") {
            return url
        }
        return Bundle.main.url(forResource: name, withExtension: "png")
    }

    private func remoteURLs(for page: Int) -> [URL] {
        let name = fileName(for: page)
        return [
            URL(string: "https://cdn.jsdelivr.net/gh/GovarJabbar/Quran-PNG@master/\(name).png"),
            URL(string: "https://raw.githubusercontent.com/GovarJabbar/Quran-PNG/master/\(name).png")
        ].compactMap { $0 }
    }

    /// Synchronous memory lookup for instant page rendering.
    func cachedImage(for page: Int) -> UIImage? {
        memoryCache.object(forKey: NSNumber(value: page))
    }

    /// Async image loader with deduplicated downloads and persistent disk caching.
    func loadPage(_ page: Int) async -> UIImage? {
        guard (1...MushafStore.totalPages).contains(page) else { return nil }

        if let mem = cachedImage(for: page) {
            return mem
        }

        // Reuse any active task for this page
        let existingTask: Task<UIImage?, Never>? = lock.withLock { inFlight[page] }
        if let existingTask {
            return await existingTask.value
        }

        let task = Task<UIImage?, Never> { [weak self] in
            guard let self else { return nil }
            let image = await self.resolvePage(page)
            self.lock.withLock {
                self.inFlight.removeValue(forKey: page)
            }
            return image
        }

        lock.withLock {
            inFlight[page] = task
        }

        return await task.value
    }

    /// Quietly warms nearby pages into cache so RTL page swiping feels instant.
    func prefetch(around page: Int) {
        let candidates = [page - 1, page + 1, page + 2]
        for candidate in candidates where (1...MushafStore.totalPages).contains(candidate) {
            if cachedImage(for: candidate) != nil { continue }
            Task.detached(priority: .utility) { [weak self] in
                _ = await self?.loadPage(candidate)
            }
        }
    }

    private func resolvePage(_ page: Int) async -> UIImage? {
        // 1. Optional bundled offline PNG inside app bundle
        if let bundleURL = bundledURL(for: page),
           let img = decodeOptimizedImage(from: bundleURL, page: page) {
            storeInMemory(img, page: page)
            return img
        }

        // 2. Persistent disk cache
        let localURL = diskURL(for: page)
        if FileManager.default.fileExists(atPath: localURL.path),
           let img = decodeOptimizedImage(from: localURL, page: page) {
            storeInMemory(img, page: page)
            return img
        }

        // 3. Remote CDN fetch with fallback mirror
        for remote in remoteURLs(for: page) {
            do {
                let (data, response) = try await session.data(from: remote)
                guard let http = response as? HTTPURLResponse,
                      (200...299).contains(http.statusCode),
                      data.count > 1024 else {
                    continue
                }

                // Persist lossless PNG bytes to disk for permanent offline reuse
                try? data.write(to: localURL, options: .atomic)

                if let img = decodeOptimizedImage(from: data, page: page) {
                    storeInMemory(img, page: page)
                    return img
                }
            } catch {
                continue
            }
        }

        return nil
    }

    private func storeInMemory(_ image: UIImage, page: Int) {
        let cost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
        memoryCache.setObject(image, forKey: NSNumber(value: page), cost: max(1, cost))
    }

    private func decodeOptimizedImage(from url: URL, page: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return createDecodedImage(from: source, page: page)
    }

    private func decodeOptimizedImage(from data: Data, page: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return createDecodedImage(from: source, page: page)
    }

    private func createDecodedImage(from source: CGImageSource, page: Int) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDisplayPixelSize
        ]
        guard var cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }

        // Pages 1 & 2 (Al-Fatihah & opening of Al-Baqarah) contain large transparent lower space
        // in the raw source PNG; trim transparent bounds so they center cleanly in the illuminated frame.
        if page == 1 || page == 2 {
            cgImage = trimTransparentBounds(cgImage, paddingRatio: 0.04) ?? cgImage
        }

        return UIImage(cgImage: cgImage)
    }

    private func trimTransparentBounds(_ image: CGImage, paddingRatio: CGFloat) -> CGImage? {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0 else { return nil }

        let bytesPerRow = width
        var alphaBuffer = [UInt8](repeating: 0, count: width * height)

        let alphaSpace = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: &alphaBuffer,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: alphaSpace,
            bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ) else {
            return nil
        }

        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        var minX = width
        var minY = height
        var maxX = 0
        var maxY = 0
        var found = false

        for y in 0..<height {
            let rowOffset = y * width
            for x in 0..<width {
                if alphaBuffer[rowOffset + x] > 16 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                    found = true
                }
            }
        }

        guard found, maxX > minX, maxY > minY else { return nil }

        let contentW = CGFloat(maxX - minX + 1)
        let contentH = CGFloat(maxY - minY + 1)
        let padX = contentW * paddingRatio
        let padY = contentH * paddingRatio

        let cropRect = CGRect(
            x: max(0, CGFloat(minX) - padX),
            y: max(0, CGFloat(minY) - padY),
            width: min(CGFloat(width) - max(0, CGFloat(minX) - padX), contentW + padX * 2),
            height: min(CGFloat(height) - max(0, CGFloat(minY) - padY), contentH + padY * 2)
        ).integral

        return image.cropping(to: cropRect)
    }
}
