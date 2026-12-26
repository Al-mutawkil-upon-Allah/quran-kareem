import SwiftUI

let navy = Color(red: 11/255, green: 37/255, blue: 69/255)
let sky = Color(red: 95/255, green: 168/255, blue: 211/255)
let paper = Color(red: 237/255, green: 247/255, blue: 252/255)

@main
struct QuranKareemApp: App {
    var body: some Scene { WindowGroup { Reader() } }
}

struct Reader: View {
    @AppStorage("bookmark") private var bookmark = 0
    @AppStorage("lastPage") private var lastPage = 1
    @State private var page: Int?      // first (right-hand) page on screen
    @State private var per = 1         // 1 in portrait, 2 in landscape
    @State private var started = false
    @State private var bars = false
    @State private var index = false
    @State private var jump = false
    @State private var number = ""

    private func first(_ n: Int, _ count: Int) -> Int { count == 2 ? n - (n + 1) % 2 : n }

    var body: some View {
        GeometryReader { geo in
            let count = geo.size.width > geo.size.height ? 2 : 1
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(Array(stride(from: 1, through: 604, by: count)), id: \.self) { start in
                        HStack(spacing: 2) {
                            ForEach(start..<(start + count), id: \.self) { p in
                                PageView(page: p, bookmark: $bookmark) { bars.toggle() }
                            }
                        }
                        .frame(width: geo.size.width, height: geo.size.height)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            .id(count) // rebuild on rotation
            .onAppear {
                let saved = !started && bookmark > 0 ? bookmark : lastPage
                started = true
                per = count
                page = nil
                DispatchQueue.main.async { page = first(saved, count) }
            }
            .onChange(of: geo.size) { _, _ in
                let current = page
                DispatchQueue.main.async { page = nil; page = current }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .background(paper.ignoresSafeArea())
        .overlay(alignment: .bottom) { if bars { toolbar } }
        .onChange(of: page) { _, p in if let p { lastPage = p } }
        .sheet(isPresented: $index) { SurahIndex { page = first($0, per); index = false } }
        .alert("الانتقال إلى صفحة", isPresented: $jump) {
            TextField("1 - 604", text: $number).keyboardType(.numberPad)
            Button("انتقال") {
                if let n = Int(number), (1...604).contains(n) { page = first(n, per) }
                number = ""
            }
            Button("إلغاء", role: .cancel) {}
        }
        .preferredColorScheme(.light)
    }

    private var toolbar: some View {
        HStack(spacing: 32) {
            Button("الفهرس", systemImage: "list.bullet") { index = true }
            Button("صفحة", systemImage: "number") { jump = true }
            Button("العلامة", systemImage: "bookmark.fill") { page = first(bookmark, per) }
                .disabled(bookmark == 0)
        }
        .padding()
        .tint(.white)
        .background(navy, in: Capsule())
        .padding(.bottom)
    }
}

struct PageView: View {
    let page: Int
    @Binding var bookmark: Int
    let tap: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Bar above the page: tap the bookmark to save or remove this page.
            HStack {
                Button { bookmark = bookmark == page ? 0 : page } label: {
                    Image(systemName: bookmark == page ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 30))
                        .foregroundStyle(bookmark == page ? Color.red : navy)
                        .frame(width: 60, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Spacer()
                Text("صفحة \(page)").foregroundStyle(navy)
            }
            .padding(.horizontal)

            Group {
                if let url = Bundle.main.url(forResource: "\(page)", withExtension: "jpg", subdirectory: "pages"),
                   let image = UIImage(contentsOfFile: url.path) {
                    Image(uiImage: image).resizable().scaledToFit()
                } else {
                    Text("الصفحة \(page) غير موجودة")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(perform: tap)
        }
    }
}
