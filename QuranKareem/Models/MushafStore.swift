import Foundation
import SwiftUI

/// Manages the active Mushaf page (1...604) and the single persistent Bookmark stored in UserDefaults.
@MainActor
final class MushafStore: ObservableObject {
    static let totalPages = 604
    private static let bookmarkDefaultsKey = "com.almutawkil.qurankareem.bookmarkedPage"

    @Published var currentPage: Int
    @Published private(set) var bookmarkedPage: Int?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.bookmarkDefaultsKey)
        if (1...Self.totalPages).contains(saved) {
            self.bookmarkedPage = saved
            self.currentPage = saved
        } else {
            self.bookmarkedPage = nil
            self.currentPage = 1
        }
    }

    func clamped(_ page: Int) -> Int {
        max(1, min(Self.totalPages, page))
    }

    func jump(to page: Int) {
        let target = clamped(page)
        if currentPage != target {
            currentPage = target
        }
    }

    func isBookmarked(_ page: Int) -> Bool {
        bookmarkedPage == page
    }

    /// Saves the specified page (default: currentPage) as the single persistent bookmark.
    /// If the exact same page is already bookmarked, removes the bookmark.
    func toggleBookmark(for page: Int? = nil) {
        let target = clamped(page ?? currentPage)
        if bookmarkedPage == target {
            bookmarkedPage = nil
            defaults.removeObject(forKey: Self.bookmarkDefaultsKey)
        } else {
            bookmarkedPage = target
            defaults.set(target, forKey: Self.bookmarkDefaultsKey)
        }
    }

    func goToBookmark() {
        guard let saved = bookmarkedPage else { return }
        jump(to: saved)
    }

    /// In two-page landscape spread mode, returns true if either visible page is bookmarked.
    func spreadContainsBookmark(rightPage: Int, leftPage: Int) -> Bool {
        bookmarkedPage == rightPage || bookmarkedPage == leftPage
    }
}
