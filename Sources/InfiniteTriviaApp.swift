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
}
@main struct InfiniteTriviaApp: App {
    var body: some Scene { WindowGroup { RootView() } }
}
struct TriviaView: View {
    var onBack: () -> Void = {}
    @AppStorage("readIDs") private var readIDs = ""
    @AppStorage("currentID") private var currentID = ""
    @State private var items: [Trivia] = []
    @State private var index = 0
    @State private var error = ""
    @State private var copied = false
    @State private var reset = false
    private var seen: Set<String> { Set(readIDs.split(separator: ",").map(String.init)) }
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if items.isEmpty {
                    Text(error.isEmpty ? "読み込み中" : error)
                } else {
                    let item = items[index]
                    HStack { Text(item.genre); Spacer(); Text("既読 \(seen.count) / \(items.count)") }
                        .font(.subheadline).foregroundStyle(.secondary)
                    ProgressView(value: Double(seen.count), total: Double(items.count))
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            Text(item.title).font(.title2.bold())
                            if let images = item.comparisonImages { ComparisonImageView(images: images).id(item.id) }
                            Divider()
                            Text(item.detail).font(.body)
                            Divider()
                            Text("出典").font(.headline)
                            ForEach(item.sources, id: \.self) { source in
                                VStack(alignment: .leading, spacing: 8) {
                                    if let url = URL(string: source.url) { Link(source.name, destination: url) }
                                    Text(source.verification).font(.caption).foregroundStyle(.secondary)
                                    Button("URLをコピー") { UIPasteboard.general.string = source.url; copied = true }.font(.caption)
                                }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                    }.id(item.id).background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))
                    HStack {
                        Button { select(index - 1) } label: { Label("前へ", systemImage: "chevron.left") }.disabled(index == 0)
                        Spacer()
                        Button { randomNext() } label: { Label("ランダム", systemImage: "shuffle") }
                        Spacer()
                        Button { next() } label: { Label("次へ", systemImage: "chevron.right") }
                    }.buttonStyle(.bordered)
                    Text("試験データ・出典未確認の項目を含みます").font(.caption2).foregroundStyle(.secondary)
                }
            }.padding().navigationTitle("無限雑学")
                .toolbar { ToolbarItem(placement: .navigationBarLeading) { Button(action: onBack) { Label("メニュー", systemImage: "chevron.left") } }; ToolbarItem(placement: .navigationBarTrailing) { Menu { Button("既読をリセット", role: .destructive) { reset = true } } label: { Image(systemName: "gearshape") } } }
                .alert("URLをコピーしました", isPresented: $copied) { Button("OK", role: .cancel) {} }
                .confirmationDialog("既読をリセットしますか？", isPresented: $reset) { Button("リセット", role: .destructive) { readIDs = ""; if !items.isEmpty { select(0) } } }
                .task { load() }
        }
    }
    private func load() {
        guard items.isEmpty else { return }
        do {
            items = try TriviaStore.load()
            if !items.isEmpty { select(items.firstIndex(where: { $0.id == currentID }) ?? 0) }
        } catch { self.error = "データ読み込みエラー: \(error.localizedDescription)" }
    }
    private func select(_ i: Int) {
        guard items.indices.contains(i) else { return }
        index = i; currentID = items[i].id
        var updated = seen; updated.insert(currentID); readIDs = updated.sorted().joined(separator: ",")
    }
    private func next() {
        guard !items.isEmpty else { return }
        let order = (1...items.count).map { (index + $0) % items.count }
        select(order.first(where: { !seen.contains(items[$0].id) }) ?? ((index + 1) % items.count))
    }
    private func randomNext() {
        let candidates = items.indices.filter { !seen.contains(items[$0].id) }
        if let i = candidates.randomElement() ?? items.indices.filter({ $0 != index }).randomElement() { select(i) }
    }
}

enum TriviaStore {
    static func load() throws -> [Trivia] {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: "TriviaData") ?? []) + (Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [])
        let selected = urls.filter { $0.lastPathComponent.range(of: #"^[0-9]{2}_[A-Za-z]+_[0-9]{3}\.json$"#, options: .regularExpression) != nil }
        let files = selected.isEmpty ? urls.filter { $0.lastPathComponent == "Trivia.json" } : selected
        var seen = Set<String>()
        return try files.sorted { $0.lastPathComponent < $1.lastPathComponent }.flatMap {
            try JSONDecoder().decode([Trivia].self, from: Data(contentsOf: $0))
        }.filter { seen.insert($0.id).inserted }
    }
}
struct ComparisonImageView: View {
    let images: [String: String]
    @State private var quality = "30"
    @State private var expanded = false
    private var image: UIImage? {
        guard let name = images[quality] else { return nil }
        let url = Bundle.main.resourceURL?.appendingPathComponent("TriviaImages").appendingPathComponent(name)
        if let url = url, let image = UIImage(contentsOfFile: url.path) { return image }
        return nil
    }
    var body: some View {
        VStack {
            if let image = image {
                Button { expanded = true } label: {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 240)
                }.buttonStyle(.plain)
            } else { Text("画像未収録").foregroundStyle(.secondary) }
            Picker("画像容量", selection: $quality) {
                Text("15KB").tag("15")
                Text("30KB").tag("30")
                Text("60KB").tag("60")
            }.pickerStyle(.segmented)
        }.sheet(isPresented: $expanded) {
            VStack {
                Button("閉じる") { expanded = false }.padding()
                if let image = image { Image(uiImage: image).resizable().scaledToFit() }
                Picker("画像容量", selection: $quality) {
                    Text("15KB").tag("15")
                Text("30KB").tag("30")
                    Text("60KB").tag("60")
                }.pickerStyle(.segmented).padding()
            }
        }
    }
}
