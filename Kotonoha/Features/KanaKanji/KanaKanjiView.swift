import SwiftUI
import SwiftData

/// 假名与汉字 tab: kana charts and the N5 kanji list. Tap any character to practise writing it.
struct KanaKanjiView: View {
    enum Pane: String, CaseIterable, Identifiable { case hiragana, katakana, kanji; var id: String { rawValue } }
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @State private var pane: Pane = .hiragana
    @State private var learned: Set<String> = []

    struct PracticeTarget: Hashable { let items: [WritableItem]; let index: Int }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Picker("", selection: $pane) {
                    Text(lang.t("平假名", "Hiragana")).tag(Pane.hiragana)
                    Text(lang.t("片假名", "Katakana")).tag(Pane.katakana)
                    Text(lang.t("汉字 N5", "Kanji N5")).tag(Pane.kanji)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 420)

                if pane == .kanji { kanjiGrid } else { kanaChart(script: pane.rawValue) }
            }
            .padding(24)
        }
        .paperBackground()
        .navigationTitle(lang.t("假名与汉字", "Kana & Kanji"))
        .navigationDestination(for: PracticeTarget.self) { t in
            WritingPracticeView(items: t.items, index: t.index)
        }
        .onAppear(perform: refresh)
    }

    private func refresh() {
        learned = StudyService.introducedIDs(ctx, kind: .kana).union(StudyService.introducedIDs(ctx, kind: .kanji))
    }

    private func kanaChart(script: String) -> some View {
        let items = store.kana.filter { $0.script == script }
        let writable = items.map(WritableItem.init(kana:))
        let rows = Dictionary(grouping: items, by: \.row)
        let rowOrder = items.map(\.row).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        return VStack(alignment: .leading, spacing: 10) {
            Text(lang.t("灰色 = 还没学过；点击任意假名练习书写", "Grey = not learned yet. Tap any kana to practise writing."))
                .font(.footnote).foregroundStyle(.secondary)
            ForEach(rowOrder, id: \.self) { row in
                HStack(spacing: 10) {
                    Text(row).font(.caption.monospaced()).foregroundStyle(.secondary).frame(width: 30)
                    ForEach(rows[row] ?? []) { k in
                        NavigationLink(value: PracticeTarget(items: writable, index: writable.firstIndex { $0.id == k.id } ?? 0)) {
                            VStack(spacing: 2) {
                                Text(k.char).font(Theme.mincho(34))
                                Text(k.romaji).font(.caption2).foregroundStyle(.secondary)
                            }
                            .frame(width: 76, height: 76)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(learned.contains(k.id) ? Theme.indigo.opacity(0.6) : Theme.rule))
                            .opacity(learned.contains(k.id) ? 1 : 0.55)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var kanjiGrid: some View {
        let writable = store.kanji.map(WritableItem.init(kanji:))
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
            ForEach(Array(store.kanji.enumerated()), id: \.element.id) { i, k in
                NavigationLink(value: PracticeTarget(items: writable, index: i)) {
                    VStack(spacing: 4) {
                        Text(k.char).font(Theme.mincho(40))
                        Text(lang.t(k.meaning)).font(.caption2).lineLimit(1).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 96)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(learned.contains(k.id) ? Theme.vermilion.opacity(0.6) : Theme.rule))
                    .opacity(learned.contains(k.id) ? 1 : 0.6)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Learn new items: short lesson per item, then they join the review queue.
struct LearnSessionView: View {
    let kind: ItemKind
    let ids: [String]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var ctx
    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @State private var index = 0
    @State private var ink = InkController()
    @State private var wordInk = WordInk()
    @State private var started = Date.now

    var body: some View {
        NavigationStack {
            Group {
                if ids.indices.contains(index) {
                    lesson(ids[index])
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "sparkles").font(.system(size: 60)).foregroundStyle(Theme.gold)
                        Text(lang.t("学了 \(ids.count) 个新内容", "Learned \(ids.count) new items")).font(.title2.weight(.semibold))
                        Text(lang.t("它们已加入复习队列，现在就可以去复习。", "They're now in your review queue."))
                            .foregroundStyle(.secondary)
                        Button(lang.t("完成", "Done")) { close() }.buttonStyle(PrimaryButtonStyle())
                    }
                    .padding(40)
                }
            }
            .paperBackground()
            .navigationTitle(lang.t("学习新内容", "Learn new"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(lang.t("结束", "End")) { close() } }
                ToolbarItem(placement: .principal) {
                    if ids.indices.contains(index) { Text("\(index + 1) / \(ids.count)").monospacedDigit().foregroundStyle(.secondary) }
                }
            }
            .onAppear { ink.pencilOnly = pencilOnly; ink.penWidth = 9 }
        }
    }

    @ViewBuilder
    private func lesson(_ id: String) -> some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            let layout = landscape ? AnyLayout(HStackLayout(alignment: .top, spacing: 24)) : AnyLayout(VStackLayout(spacing: 20))
            ScrollView {
                VStack(spacing: 20) {
                    layout {
                        info(id).frame(maxWidth: .infinity, alignment: .leading).paperCard(padding: 28)
                        if let strokes = strokeSet(for: id) {
                            VStack(spacing: 12) {
                                Text(lang.t("跟着描一遍", "Trace it once")).font(.headline)
                                WritingPad(strokes: strokes, showModel: true, reveal: false, highlightStroke: nil, controller: ink)
                                    .frame(maxWidth: 360, maxHeight: 360)
                                ToolPalette(controller: ink)
                            }
                            .frame(maxWidth: .infinity)
                            .paperCard()
                        } else if kind == .vocab, let v = store.vocabItem(id) {
                            VStack(spacing: 12) {
                                Text(lang.t("跟着写一遍", "Trace it once")).font(.headline)
                                WordWritingView(ink: wordInk, showModel: true, reveal: false, maxCell: 150)
                                WordToolBar(ink: wordInk)
                            }
                            .frame(maxWidth: .infinity)
                            .paperCard()
                            .onAppear { wordInk.configure(word: v.word, store: store, pencilOnly: pencilOnly) }
                            .id(id)
                        }
                    }
                    Button(index + 1 < ids.count ? lang.t("记住了，下一个", "Got it, next") : lang.t("完成本组", "Finish set")) { next() }
                        .buttonStyle(PrimaryButtonStyle())
                }
                .padding(24)
            }
        }
    }

    @ViewBuilder
    private func info(_ id: String) -> some View {
        switch kind {
        case .kana:
            if let k = store.kanaItem(id) {
                VStack(alignment: .leading, spacing: 16) {
                    StrokeOrderAnimation(strokes: k.strokes).frame(width: 220, height: 220)
                    HStack(alignment: .firstTextBaseline, spacing: 20) {
                        Text(k.char).font(Theme.mincho(64))
                        Text(k.romaji).font(.system(size: 44, weight: .semibold, design: .rounded))
                        Button { Speaker.shared.speak(k.char) } label: { Image(systemName: "speaker.wave.2.fill").font(.title2) }
                    }
                    if let word = store.vocab.first(where: { $0.reading.hasPrefix(k.char) }) {
                        Text(lang.t("例词：", "Example: ") + "\(word.word)（\(word.reading)）" + lang.t(word.meaning))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        case .kanji:
            if let k = store.kanjiItem(id) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 20) {
                        StrokeOrderAnimation(strokes: k.strokes).frame(width: 200, height: 200)
                        Text(k.char).font(Theme.mincho(110))
                    }
                    KanjiDetailBlock(kanji: k)
                }
            }
        case .vocab:
            if let v = store.vocabItem(id) {
                VocabDetailBlock(vocab: v).onAppear { Speaker.shared.speak(v.reading) }
            }
        case .grammar:
            if let g = store.grammarItem(id) { GrammarDetailBlock(grammar: g) }
        default:
            EmptyView()
        }
    }

    private func strokeSet(for id: String) -> StrokeSet? {
        switch kind {
        case .kana: return store.kanaItem(id)?.strokes
        case .kanji: return store.kanjiItem(id)?.strokes
        default: return nil
        }
    }

    private func next() {
        StudyService.introduce(ctx, contentIDs: [ids[index]], kind: kind)
        index += 1
        ink.clear()
    }

    private func close() {
        StudyService.addStudyTime(ctx, seconds: Int(Date.now.timeIntervalSince(started)))
        dismiss()
    }
}
