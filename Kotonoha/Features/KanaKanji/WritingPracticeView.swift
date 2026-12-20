import SwiftUI
import SwiftData

/// Kana/kanji writing practice: stroke-order animation on one side, Apple Pencil 田字格 on the other.
struct WritingPracticeView: View {
    let items: [WritableItem]
    @State var index: Int
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @AppStorage(SettingsKey.leftHanded) private var leftHanded = false

    @State private var mode: WritingMode = .trace
    @State private var ink = InkController()
    @State private var result: StrokeCheckResult?
    @State private var reveal = false
    @State private var streak = 0

    private var item: WritableItem { items[index] }

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            Group {
                if landscape {
                    HStack(alignment: .top, spacing: 24) {
                        if leftHanded { padColumn; infoColumn.frame(width: geo.size.width * 0.38) }
                        else { infoColumn.frame(width: geo.size.width * 0.38); padColumn }
                    }
                } else {
                    VStack(spacing: 20) {
                        infoColumn.frame(maxHeight: geo.size.height * 0.38)
                        padColumn
                    }
                }
            }
            .padding(24)
        }
        .paperBackground()
        .navigationTitle(item.char)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { move(-1) } label: { Image(systemName: "chevron.left") }.disabled(index == 0)
                Text("\(index + 1) / \(items.count)").monospacedDigit().foregroundStyle(.secondary)
                Button { move(1) } label: { Image(systemName: "chevron.right") }.disabled(index >= items.count - 1)
            }
        }
        .onAppear { ink.pencilOnly = pencilOnly; ink.penWidth = 9 }
        .onChange(of: ink.pencilOnly) { _, v in pencilOnly = v }
        .onChange(of: ink.strokeCount) { _, _ in if reveal == false { result = nil } }
    }

    // MARK: Columns

    private var infoColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            StrokeOrderAnimation(strokes: item.strokes)
                .frame(maxWidth: 280, maxHeight: 280)
                .frame(maxWidth: .infinity)
            Text(lang.t("点击动画重播笔顺", "Tap to replay stroke order"))
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
            ScrollView { details.frame(maxWidth: .infinity, alignment: .leading) }
        }
        .paperCard()
    }

    @ViewBuilder private var details: some View {
        if item.kind == .kana, let k = store.kanaItem(item.id) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Badge(text: k.script == "hiragana" ? lang.t("平假名", "Hiragana") : lang.t("片假名", "Katakana"), color: Theme.indigo)
                    Badge(text: "\(k.strokes.count) " + lang.t("画", "strokes"), color: .secondary)
                }
                Text(k.romaji).font(.system(.largeTitle, design: .rounded).weight(.semibold))
                Button { Speaker.shared.speak(k.char) } label: { Label(lang.t("发音", "Play"), systemImage: "speaker.wave.2") }
            }
        } else if let k = store.kanjiItem(item.id) {
            KanjiDetailBlock(kanji: k)
        }
    }

    private var padColumn: some View {
        VStack(spacing: 16) {
            Picker("", selection: $mode) {
                ForEach(WritingMode.allCases) { m in Text(m.title(lang)).tag(m) }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 360)
            .onChange(of: mode) { _, _ in resetPad() }

            WritingPad(strokes: item.strokes, showModel: mode == .trace, reveal: reveal,
                       highlightStroke: result?.firstBadStroke, controller: ink)
                .frame(maxWidth: 520, maxHeight: 520)

            if let result {
                Label(result.message(lang), systemImage: result.isCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(result.isCorrect ? Theme.matcha : Theme.vermilion)
                    .font(.headline)
            }

            HStack(spacing: 12) {
                ToolPalette(controller: ink)
                Spacer(minLength: 8)
                Button(lang.t("看答案", "Show")) { reveal.toggle() }
                    .buttonStyle(SecondaryButtonStyle())
                Button(lang.t("检查", "Check")) { check() }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(ink.strokeCount == 0)
            }
            .frame(maxWidth: 620)
            if streak > 0 {
                Text(lang.t("连续正确 \(streak) 次", "\(streak) correct in a row")).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Actions

    private func check() {
        let r = StrokeChecker.check(drawing: ink.drawing, box: ink.canvasBounds, reference: item.strokes)
        result = r
        reveal = true
        streak = r.isCorrect ? streak + 1 : 0
        StudyService.logPractice(ctx, contentID: item.id, correct: r.isCorrect)
        if r.isCorrect && streak >= 2 && mode != .recall {
            // Nudge forward: trace → copy → recall.
            mode = mode == .trace ? .copy : .recall
            streak = 0
        }
    }

    private func resetPad() {
        ink.clear()
        result = nil
        reveal = false
    }

    private func move(_ d: Int) {
        let n = index + d
        guard items.indices.contains(n) else { return }
        index = n
        mode = .trace
        streak = 0
        resetPad()
    }
}

/// Readings, meanings and 中日对照 notes for one kanji.
struct KanjiDetailBlock: View {
    let kanji: KanjiItem
    @Environment(\.appLanguage) private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Badge(text: kanji.level)
                Badge(text: "\(kanji.strokeCount) " + lang.t("画", "strokes"), color: .secondary)
                if kanji.zhForm != kanji.char {
                    Badge(text: lang.t("简体：", "Simplified: ") + kanji.zhForm, color: Theme.indigo)
                }
            }
            Text(lang.t(kanji.meaning)).font(.title3.weight(.semibold))
            if !kanji.onyomi.isEmpty {
                LabeledContent(lang.t("音读", "On'yomi")) { Text(kanji.onyomi.joined(separator: "、")) }
            }
            if !kanji.kunyomi.isEmpty {
                LabeledContent(lang.t("训读", "Kun'yomi")) {
                    Text(kanji.kunyomi.map { $0.replacingOccurrences(of: ".", with: "·") }.joined(separator: "、"))
                }
            }
            Divider()
            ForEach(kanji.compounds, id: \.word) { c in
                HStack(alignment: .firstTextBaseline) {
                    Text(c.word).font(Theme.mincho(22))
                    Text(c.reading).foregroundStyle(.secondary)
                    Spacer()
                    Text(lang.t(c.meaning)).font(.callout)
                    Button { Speaker.shared.speak(c.reading) } label: { Image(systemName: "speaker.wave.2") }
                        .buttonStyle(.borderless)
                }
            }
            if let note = kanji.note {
                Label(lang.t(note), systemImage: "lightbulb")
                    .font(.callout)
                    .padding(10)
                    .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }
}
