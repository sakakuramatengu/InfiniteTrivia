import SwiftUI
import UIKit

struct RootView: View {
    @State private var screen = 0
    @State private var selectedGenres: Set<String> = []
    private let gold = Color(red: 0.96, green: 0.82, blue: 0.55)
    var body: some View {
        ZStack {
            if screen == 0 {
                TitleScreen { withAnimation(.easeInOut(duration: 0.35)) { screen = 1 } }
                    .transition(.opacity)
            } else {
                CurlCard(index: screen - 1, count: 3, ids: ["menu", "genres", "cards"], onSelect: { _ in }, gestures: false) { page in
                    if page == 0 { menu }
                    else if page == 1 { GenreSelectionView(onBack: { screen = 1 }, onStart: { chosen in selectedGenres = chosen; screen = 3 }) }
                    else { TriviaView(onBack: { screen = 2 }, selectedGenres: selectedGenres) }
                }.transition(.opacity)
            }
        }
    }
    private var menu: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text("INFINITE TRIVIA").font(.caption.monospaced()).tracking(4)
                Text("無限雑学").font(.largeTitle.bold())
                Text("知識の世界へようこそ").font(.subheadline).foregroundStyle(.white.opacity(0.7))
                Divider().overlay(gold.opacity(0.4))
                mode("カードモード", "CARD MODE", "ジャンルを選んで雑学を楽しむ", "square.stack", true)
                mode("クイズモード", "QUIZ MODE", "問題を解いて知識を深める", "brain.head.profile")
                mode("タイムラインモード", "TIMELINE MODE", "雑学を連続して読む", "list.bullet")
                mode("スワイプモード", "SWIPE MODE", "上下スワイプで雑学を探索", "arrow.up.arrow.down")
                mode("AI雑学", "AI TRIVIA", "AIで知識をさらに深める", "sparkles")
                mode("設定", "SETTINGS", "アプリの各種設定", "gearshape")
                Text("収録雑学数：\((try? TriviaStore.load().count) ?? 0)件  ·  Ver0.7.2").font(.caption).foregroundStyle(.white.opacity(0.5))
            }.padding(24)
        }.foregroundStyle(gold)
        .background(Color(red: 0.03, green: 0.09, blue: 0.18).ignoresSafeArea())
    }
    private func mode(_ title: String, _ english: String, _ detail: String, _ icon: String, _ enabled: Bool = false) -> some View {
        Button {
            screen = 2
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.title2).frame(width: 36)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(english).font(.caption2).tracking(1)
                    Text(detail).font(.caption).foregroundStyle(.white.opacity(enabled ? 0.8 : 0.35))
                }
                Spacer()
                if enabled { Image(systemName: "chevron.right") }
                else { Text("SOON").font(.caption2) }
            }.padding(14).foregroundStyle(enabled ? gold : Color.gray)
            .background(Color.white.opacity(enabled ? 0.09 : 0.035), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(enabled ? gold.opacity(0.8) : Color.gray.opacity(0.3)))
        }.buttonStyle(.plain).disabled(!enabled)
    }
}
struct TitleScreen: View {
    let onStart: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let gold = Color(red: 0.96, green: 0.82, blue: 0.55)
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(red: 0.02, green: 0.06, blue: 0.15)
                if let url = Bundle.main.url(forResource: "TitleBackground", withExtension: "png"),
                   let image = UIImage(contentsOfFile: url.path) {
                    Image(uiImage: image).resizable().scaledToFit().frame(width: geo.size.width, height: geo.size.height)
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "book").font(.system(size: 65))
                        Text("無限雑学").font(.system(size: 48, weight: .bold, design: .serif))
                        Text("Infinite Trivia").font(.title2)
                        Image(systemName: "infinity").font(.system(size: 70))
                    }.foregroundStyle(gold).position(x: geo.size.width/2, y: geo.size.height*0.36)
                }
                TimelineView(.animation(minimumInterval: 1.0/30.0, paused: reduceMotion)) { context in
                    let phase = context.date.timeIntervalSinceReferenceDate * Double.pi
                    Text("START").font(.system(size: 28, weight: .semibold, design: .serif)).tracking(8)
                        .foregroundStyle(gold)
                        .opacity(reduceMotion ? 1 : 0.25 + 0.75 * (1 + cos(phase))/2)
                }.position(x: geo.size.width/2, y: geo.size.height*0.80)
                Text("Ver0.7.2").font(.caption).foregroundStyle(gold.opacity(0.7))
                    .position(x: geo.size.width/2, y: geo.size.height*0.94)
            }.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
            .onTapGesture(perform: onStart)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onStart() }
        }.ignoresSafeArea()
    }
}
