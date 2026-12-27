import SwiftUI
import UIKit

struct Trivia: Codable, Identifiable {
    struct Source: Codable, Hashable {
        let name: String
        let url: String
        let verification: String
    }
    let id: String
    let genre: String
    let title: String
    let teaser: String
    let detail: String
    let sources: [Source]
    let comparisonImages: [String: String]?
    let imageName: String?
}
@main struct InfiniteTriviaApp: App {
    var body: some Scene { WindowGroup { RootView() } }
}
struct TriviaView: View {
    var onBack: () -> Void = {}
    @AppStorage("readIDs") private var readIDs = ""
    @AppStorage("currentID") private var currentID = ""
    @AppStorage("genrePositions") private var genrePositions = "{}"
    @State private var activeGenre = ""
    @State private var sourceInfo = false
    @AppStorage("selectedGenre") private var genre = "全ジャンル"
    @State private var allItems: [Trivia] = []
    @State private var items: [Trivia] = []
    @State private var index = 0
    @State private var error = ""
    @State private var copied = false
    @State private var reset = false
    @State private var turning = false
    @State private var jump = false
    @State private var jumpNumber = ""
    private var seen: Set<String> { Set(readIDs.split(separator: ",").map(String.init)) }
    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                if items.isEmpty {
                    Text(error.isEmpty ? "読み込み中" : error)
                } else {
                    let item = items[index]
                    HStack { Text(item.genre); Spacer(); Text("既読 \(items.filter { seen.contains($0.id) }.count) / \(items.count)") }
                        .font(.subheadline).foregroundStyle(.secondary)
                    HStack {
                        Text(MangaSceneStore.scenes[item.id]?.isAvailable == true ? "素材合成" : (item.imageName == nil ? "画像なし" : "JPEG")).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button { jumpNumber = String(index + 1); jump = true } label: {
                            Label("現在位置 \(index + 1) / \(items.count)", systemImage: "arrow.right.circle").font(.subheadline.bold())
                        }.disabled(turning)
                    }
                    ProgressView(value: Double(index + 1), total: Double(items.count))
                    CurlCard(index: index, count: items.count, ids: items.map(\.id), onSelect: { select($0) }, onTransition: { turning = $0 }) { page in
                        let item = items[page]
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            if let scene = MangaSceneStore.scenes[item.id], scene.isAvailable { MangaSceneView(scene: scene) }
                            else if let name = item.imageName { SharedImageView(name: name) }
                            Text(item.title).font(.title3.bold())
                            Text(item.detail).font(.body)
                            ForEach(item.sources, id: \.self) { source in
                                HStack(spacing: 6) {
                                    Text("出典：").foregroundStyle(.secondary)
                                    if let url = URL(string: source.url) { Link(source.name.replacingOccurrences(of: "（出典候補）", with: ""), destination: url) }
                                    Button { UIPasteboard.general.string = source.url; copied = true } label: { Image(systemName: "doc.on.doc") }.accessibilityLabel("URLをコピー")
                                }.font(.caption)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    }.background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))
                    }
                    HStack {
                        Button { requestPage(index - 1) } label: { Label("前へ", systemImage: "chevron.left") }.disabled(index == 0)
                        Spacer()
                        Button { randomNext() } label: { Label("ランダム", systemImage: "shuffle") }
                        Spacer()
                        Button { next() } label: { Label("次へ", systemImage: "chevron.right") }
                    }.buttonStyle(.bordered).disabled(turning)
                }
            }.padding(.horizontal, 10).padding(.vertical, 4).navigationTitle("").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .navigationBarLeading) { Button(action: onBack) { Label("メニュー", systemImage: "chevron.left") } }; ToolbarItem(placement: .navigationBarTrailing) { Menu { Picker("ジャンル", selection: $genre) { Text("全ジャンル").tag("全ジャンル"); ForEach(Array(Set(allItems.map(\.genre))).sorted(), id: \.self) { g in Text("\(g)（\(allItems.filter { $0.genre == g }.count)件）").tag(g) } }; Button("出典について") { sourceInfo = true }; Button("既読をリセット", role: .destructive) { reset = true } } label: { Image(systemName: "gearshape") }.disabled(turning) } }
                .alert("出典について", isPresented: $sourceInfo) { Button("OK", role: .cancel) {} } message: { Text("試験データには出典との個別照合が未完了の項目があります。") }
                .alert("URLをコピーしました", isPresented: $copied) { Button("OK", role: .cancel) {} }
                .confirmationDialog("既読をリセットしますか？", isPresented: $reset) { Button("リセット", role: .destructive) { readIDs = ""; if !items.isEmpty { select(0) } } }
                .sheet(isPresented: $jump) {
                    JumpNumberView(number: $jumpNumber, count: items.count, onCancel: { jump = false }, onMove: { n in jump = false; requestPage(n - 1) })
                        .presentationDetents([.height(240)])
                        .presentationDragIndicator(.visible)
                }
                .task { load() }.onChange(of: genre) { _ in applyGenre() }
        }
    }
    private func load() {
        guard items.isEmpty else { return }
        do {
            allItems = try TriviaStore.load()
            applyGenre()
        } catch { self.error = "データ読み込みエラー: \(error.localizedDescription)" }
    }
    private func applyGenre() {
        let saved = (try? JSONDecoder().decode([String: String].self, from: Data(genrePositions.utf8))) ?? [:]
        let previous = saved[genre] ?? (activeGenre.isEmpty ? currentID : "")
        activeGenre = genre
        items = genre == "全ジャンル" ? allItems : allItems.filter { $0.genre == genre }
        index = 0
        if !items.isEmpty { select(items.firstIndex(where: { $0.id == previous }) ?? 0) }
    }
    private func select(_ i: Int) {
        guard items.indices.contains(i) else { return }
        index = i; currentID = items[i].id
        var saved = (try? JSONDecoder().decode([String: String].self, from: Data(genrePositions.utf8))) ?? [:]
        saved[activeGenre.isEmpty ? genre : activeGenre] = currentID
        if let data = try? JSONEncoder().encode(saved), let json = String(data: data, encoding: .utf8) { genrePositions = json }
        var updated = seen; updated.insert(currentID); readIDs = updated.sorted().joined(separator: ",")
    }
    private func requestPage(_ i: Int) {
        guard !turning, items.indices.contains(i), i != index else { return }
        turning = true
        index = i
    }
    private func next() {
        guard !turning, !items.isEmpty else { return }
        let order = (1...items.count).map { (index + $0) % items.count }
        requestPage(order.first(where: { !seen.contains(items[$0].id) }) ?? ((index + 1) % items.count))
    }
    private func randomNext() {
        let candidates = items.indices.filter { !seen.contains(items[$0].id) }
        if let i = candidates.randomElement() ?? items.indices.filter({ $0 != index }).randomElement() { requestPage(i) }
    }
}

enum TriviaStore {
    static func load() throws -> [Trivia] {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: "TriviaData") ?? []) + (Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [])
        let selected = urls.filter { $0.lastPathComponent.range(of: #"^\[Text\][0-9]{2}_[A-Za-z]+_[0-9]{3}\.json$"#, options: .regularExpression) != nil }
        let files = selected.isEmpty ? urls.filter { $0.lastPathComponent == "Trivia.json" } : selected
        var seen = Set<String>()
        return try files.sorted { $0.lastPathComponent < $1.lastPathComponent }.flatMap {
            try JSONDecoder().decode([Trivia].self, from: Data(contentsOf: $0))
        }.filter { seen.insert($0.id).inserted }
    }
}
struct SharedImageView: View {
    let name: String
    @State private var expanded = false
    private var image: UIImage? {
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("TriviaImages").appendingPathComponent(name) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }
    var body: some View {
        if let image = image {
            Button { expanded = true } label: {
                Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity).frame(maxHeight: 240)
            }.buttonStyle(.plain).sheet(isPresented: $expanded) {
                VStack { Button("閉じる") { expanded = false }.padding(); Image(uiImage: image).resizable().scaledToFit() }
            }
        }
    }
}
struct CurlCard<Content: View>: UIViewControllerRepresentable {
    let index: Int
    let count: Int
    let ids: [String]
    let onSelect: (Int) -> Void
    var gestures = true
    var onTransition: (Bool) -> Void = { _ in }
    @ViewBuilder let content: (Int) -> Content
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> UIPageViewController {
        let vc = UIPageViewController(transitionStyle: .pageCurl, navigationOrientation: .horizontal, options: [.spineLocation: UIPageViewController.SpineLocation.min.rawValue])
        vc.dataSource = gestures ? context.coordinator : nil
        vc.delegate = context.coordinator
        vc.isDoubleSided = false
        vc.setViewControllers([context.coordinator.page(index)], direction: .forward, animated: false)
        return vc
    }
    func updateUIViewController(_ vc: UIPageViewController, context: Context) {
        let c = context.coordinator
        let changed = c.parent.ids != ids
        c.parent = self
        guard !c.busy else { return }
        let old = vc.viewControllers?.first?.view.tag ?? index
        if changed || old != index {
            c.busy = true
            vc.view.isUserInteractionEnabled = false
            vc.setViewControllers([c.page(index)], direction: index >= old ? .forward : .reverse, animated: !changed) { _ in
                c.busy = false
                vc.view.isUserInteractionEnabled = true
                if c.parent.gestures, !changed, let visible = vc.viewControllers?.first?.view.tag { c.parent.onSelect(visible) }
                c.parent.onTransition(false)
            }
        } else if gestures, let host = vc.viewControllers?.first as? UIHostingController<Content> {
            host.rootView = content(index)
        }
    }
    class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: CurlCard
        var busy = false
        init(_ parent: CurlCard) { self.parent = parent }
        func page(_ i: Int) -> UIViewController {
            let host = UIHostingController(rootView: parent.content(i))
            host.view.tag = i
            host.view.backgroundColor = .secondarySystemBackground
            return host
        }
        func pageViewController(_ vc: UIPageViewController, viewControllerBefore v: UIViewController) -> UIViewController? {
            let i = v.view.tag - 1
            return i >= 0 && i < parent.count ? page(i) : nil
        }
        func pageViewController(_ vc: UIPageViewController, viewControllerAfter v: UIViewController) -> UIViewController? {
            let i = v.view.tag + 1
            return i < parent.count ? page(i) : nil
        }
        func pageViewController(_ vc: UIPageViewController, willTransitionTo pendingViewControllers: [UIViewController]) { busy = true; parent.onTransition(true) }
        func pageViewController(_ vc: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
            busy = false
            if completed, let i = vc.viewControllers?.first?.view.tag { parent.onSelect(i) }
            parent.onTransition(false)
        }
    }
}

private struct JumpNumberView: View {
    @Binding var number: String
    let count: Int
    let onCancel: () -> Void
    let onMove: (Int) -> Void
    @FocusState private var focused: Bool
    private var valid: Bool { Int(number).map { $0 >= 1 && $0 <= count } ?? false }
    var body: some View {
        VStack(spacing: 12) {
            Text("番号指定移動").font(.headline)
            Text("1〜\(count)の番号を入力してください").font(.subheadline)
            TextField("番号", text: $number)
                .font(.system(size: 17))
                .keyboardType(.numberPad)
                .focused($focused)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            HStack {
                Button("キャンセル", action: onCancel)
                Spacer()
                Button("移動") { if let n = Int(number), valid { onMove(n) } }.disabled(!valid)
            }.padding(.horizontal, 8)
        }.padding(20)
        .onAppear { focused = true }
    }
}
