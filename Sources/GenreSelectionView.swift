import SwiftUI
struct GenreSelectionView: View {
    let onBack: () -> Void
    let onStart: (Set<String>) -> Void
    @AppStorage("readIDs") private var readIDs = ""
    @AppStorage("selectedGenre") private var legacy = "全ジャンル"
    @AppStorage("selectedGenresV2") private var stored = ""
    @State private var items: [Trivia] = []
    @State private var chosen: Set<String> = []
    @State private var error = ""
    @State private var loaded = false
    private let gold = Color(red: 0.96, green: 0.82, blue: 0.55)
    private let panel = Color(red: 0.07, green: 0.14, blue: 0.23)
    private var genres: [String] { var seen = Set<String>(); return items.map(\.genre).filter { seen.insert($0).inserted } }
    private var read: Set<String> { Set(readIDs.split(separator: ",").map(String.init)) }
    private var filtered: [Trivia] { items.filter { chosen.contains($0.genre) } }
    private func count(_ values: [Trivia]) -> Int { values.filter { read.contains($0.id) }.count }
    private func save() { if let data = try? JSONEncoder().encode(chosen.sorted()), let value = String(data: data, encoding: .utf8) { stored = value } }
    private func toggle(_ genre: String) { if chosen.contains(genre) { chosen.remove(genre) } else { chosen.insert(genre) }; save() }
    private var start: some View {
        VStack(spacing: 5) {
            HStack { Text("選択中：\(chosen.count)ジャンル"); Spacer(); Text("\(filtered.count)件") }.font(.subheadline)
            HStack { Text("既読：\(count(filtered))件"); Spacer(); Text("未読：\(filtered.count-count(filtered))件") }.font(.caption)
            Button { save(); onStart(chosen) } label: {
                Label("カードモード開始", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity).padding(12).foregroundStyle(Color.black).background(chosen.isEmpty ? Color.gray : gold, in: RoundedRectangle(cornerRadius: 12))
            }.disabled(chosen.isEmpty)
        }
    }
    var body: some View {
        VStack(spacing: 8) {
            HStack { Button(action: onBack) { Image(systemName: "chevron.left").padding(10) }; Spacer(); Text("ジャンル選択").font(.headline); Spacer(); Image(systemName: "square.stack").padding(10) }
            ScrollView {
                VStack(spacing: 12) {
                    if !error.isEmpty { Text(error) }
                    Text("読みたいジャンルを選択してください").font(.subheadline)
                    statistics(items)
                    start
                    HStack {
                        Button { chosen = chosen.count == genres.count ? [] : Set(genres); save() } label: { Label("全ジャンル", systemImage: chosen.count == genres.count && !genres.isEmpty ? "checkmark.square.fill" : "square") }
                        Spacer()
                        Button("選択解除") { chosen = []; save() }
                    }
                    ForEach(genres, id: \.self) { genre in
                        Button { toggle(genre) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: chosen.contains(genre) ? "checkmark.square.fill" : "square").font(.title2)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(genre).font(.headline)
                                    statistics(items.filter { $0.genre == genre })
                                }
                            }.padding(12).background(panel, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(chosen.contains(genre) ? gold.opacity(0.7) : Color.gray.opacity(0.3)))
                        }.buttonStyle(.plain).accessibilityAddTraits(chosen.contains(genre) ? .isSelected : [])
                    }
                    start
                }.padding(16)
            }
        }.foregroundStyle(gold).background(Color(red: 0.03, green: 0.08, blue: 0.15).ignoresSafeArea())
        .task {
            guard !loaded else { return }
            do {
                items = try TriviaStore.load()
                if let saved = try? JSONDecoder().decode([String].self, from: Data(stored.utf8)) { chosen = Set(saved).intersection(Set(genres)) }
                else { chosen = Set(genres) }
                loaded = true
            } catch { self.error = "データ読み込みエラー: \(error.localizedDescription)" }
        }
    }
    private func statistics(_ values: [Trivia]) -> some View {
        let n = count(values)
        let ratio = values.isEmpty ? 0.0 : Double(n)/Double(values.count)
        return VStack(alignment: .leading, spacing: 5) {
            HStack { Text("収録 \(values.count)件"); Spacer(); Text("既読 \(n)件"); Spacer(); Text("未読 \(values.count-n)件") }.font(.caption)
            ProgressView(value: ratio).tint(gold)
            Text("読破率：\(ratio*100, specifier: "%.1f")%").font(.caption)
        }
    }
}
