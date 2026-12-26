import SwiftUI

let navy = Color(red: 11/255, green: 37/255, blue: 69/255)
let sky = Color(red: 95/255, green: 168/255, blue: 211/255)
let paper = Color(red: 0.93, green: 0.97, blue: 0.99)

@main
struct QuranKareemApp: App {
    var body: some Scene { WindowGroup { Reader() } }
}

struct Reader: View {
    @AppStorage("bookmark") private var bookmark = 0
    @AppStorage("lastPage") private var lastPage = 1
    @State private var page: Int?
    @State private var bars = false
    @State private var index = false
    @State private var jump = false
    @State private var number = ""

    var body: some View {
        GeometryReader { geo in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(1...604, id: \.self) { p in
                        PageView(page: p, width: geo.size.width, bookmark: $bookmark)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .onTapGesture { bars.toggle() }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            .id(geo.size.width) // rebuild on rotation so the page stays aligned
            .onAppear {
                let target = page ?? (bookmark > 0 ? bookmark : lastPage)
                page = nil
                DispatchQueue.main.async { page = target }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .background(paper)
        .ignoresSafeArea()
        .overlay(alignment: .bottom) { if bars { toolbar } }
        .statusBarHidden(!bars)
        .onChange(of: page) { _, p in if let p { lastPage = p } }
        .sheet(isPresented: $index) { SurahIndex { page = $0; index = false } }
        .alert("الانتقال إلى صفحة", isPresented: $jump) {
            TextField("1 - 604", text: $number).keyboardType(.numberPad)
            Button("انتقال") {
                if let n = Int(number), (1...604).contains(n) { page = n }
                number = ""
            }
            Button("إلغاء", role: .cancel) {}
        }
    }

    private var toolbar: some View {
        HStack(spacing: 32) {
            Button("الفهرس", systemImage: "list.bullet") { index = true }
            Button("صفحة", systemImage: "number") { jump = true }
            Button("العلامة", systemImage: "bookmark.fill") { page = bookmark }
                .disabled(bookmark == 0)
        }
        .padding()
        .foregroundStyle(.white)
        .tint(sky)
        .background(navy, in: Capsule())
        .padding(.bottom)
    }
}

struct PageView: View {
    let page: Int
    let width: CGFloat
    @Binding var bookmark: Int

    var body: some View {
        ScrollView {
            if let url = Bundle.main.url(forResource: "\(page)", withExtension: "jpg", subdirectory: "pages"),
               let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: width)
                    .overlay(alignment: .topLeading) { ribbon }
            } else {
                Text("الصفحة \(page) غير موجودة").padding(100)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    // The bookmark sits on the page itself: tap to set or remove it.
    private var ribbon: some View {
        Button { bookmark = bookmark == page ? 0 : page } label: {
            Image(systemName: bookmark == page ? "bookmark.fill" : "bookmark")
                .resizable()
                .frame(width: width * 0.04, height: width * 0.075)
                .foregroundStyle(bookmark == page ? Color.red : sky.opacity(0.6))
                .padding(.horizontal, width * 0.08)
                .padding(.top, 4)
                .contentShape(Rectangle())
        }
    }
}
