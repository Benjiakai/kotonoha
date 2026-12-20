import SwiftUI
import SwiftData
import PencilKit

/// Wraps subviews onto new lines like text.
struct FlowLayout: Layout {
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, lineH: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > maxWidth, x > 0 { y += lineH + lineSpacing; x = 0; lineH = 0 }
            x += s.width
            lineH = max(lineH, s.height)
            widest = max(widest, x)
        }
        return CGSize(width: proposal.width ?? widest, height: y + lineH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX { y += lineH + lineSpacing; x = bounds.minX; lineH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width
            lineH = max(lineH, s.height)
        }
    }
}

struct DisplayToken: Identifiable {
    let id: Int
    let text: String
    let reading: String?
    let gloss: LocalizedText?

    /// Glossed words stay whole; plain kana runs split into characters so lines can wrap anywhere.
    static func make(from tokens: [PassageToken]) -> [DisplayToken] {
        var out: [DisplayToken] = []
        for t in tokens {
            if t.g != nil {
                out.append(DisplayToken(id: out.count, text: t.t, reading: t.r, gloss: t.g))
            } else {
                for ch in t.t { out.append(DisplayToken(id: out.count, text: String(ch), reading: nil, gloss: nil)) }
            }
        }
        return out
    }
}

/// One word with optional furigana; tap a glossed word for a dictionary popover.
struct TokenView: View {
    let token: DisplayToken
    let fontSize: CGFloat
    let showFurigana: Bool
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @State private var showGloss = false
    @State private var added = false

    var body: some View {
        VStack(spacing: 0) {
            Text(token.reading ?? " ")
                .font(.system(size: fontSize * 0.42))
                .foregroundStyle(.secondary)
                .opacity(showFurigana && token.reading != nil ? 1 : 0)
                .fixedSize()
            Text(token.text)
                .font(Theme.mincho(fontSize))
                .fixedSize()
                .background(alignment: .bottom) {
                    if token.gloss != nil {
                        Rectangle().fill(Theme.indigo.opacity(showGloss ? 0.5 : 0.18)).frame(height: 2)
                    }
                }
        }
        .contentShape(Rectangle())
        .onTapGesture { if token.gloss != nil { showGloss = true } }
        .popover(isPresented: $showGloss) { glossCard.presentationCompactAdaptation(.popover) }
    }

    private var glossCard: some View {
        let reading = token.reading ?? token.text
        let vocab = store.vocabItem(word: token.text)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(token.text).font(Theme.mincho(30))
                Text(reading).foregroundStyle(.secondary)
                Button { Speaker.shared.speak(reading) } label: { Image(systemName: "speaker.wave.2.fill") }
                    .buttonStyle(.borderless)
            }
            if let g = token.gloss { Text(lang.t(g)).font(.title3) }
            if let v = vocab, let a = v.pitch?.first { PitchAccentView(reading: v.reading, accent: a) }
            if let v = vocab {
                let known = StudyService.introducedIDs(ctx, kind: .vocab).contains(v.id)
                Button {
                    StudyService.introduce(ctx, contentIDs: [v.id], kind: .vocab)
                    added = true
                } label: {
                    Label(known || added ? lang.t("已在复习中", "In your reviews") : lang.t("加入复习", "Add to reviews"),
                          systemImage: known || added ? "checkmark" : "plus")
                }
                .disabled(known || added)
            }
        }
        .padding(18)
        .frame(minWidth: 240)
    }
}

/// List of graded passages.
struct PassageListView: View {
    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang

    var body: some View {
        List(store.passages) { p in
            NavigationLink(value: p) {
                HStack(spacing: 16) {
                    Badge(text: p.level, color: Theme.indigo)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(p.titleJa).font(Theme.mincho(24))
                        Text(lang.t(p.title) + " · " + lang.t("\(p.questions.count) 题", "\(p.questions.count) questions"))
                            .font(.callout).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .paperBackground()
        .navigationTitle(lang.t("阅读与听力", "Reading & Listening"))
        .navigationDestination(for: Passage.self) { p in ReaderView(passage: p) }
    }
}

/// Passage on the left (furigana, lookup, Pencil annotation), questions and scratchpad on the right.
struct ReaderView: View {
    let passage: Passage
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.showFurigana) private var showFurigana = true
    @AppStorage(SettingsKey.readerFontSize) private var fontSize: Double = 26
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @State private var annotating = false
    @State private var annotationInk = InkController(penWidth: 3)
    @State private var scratchInk = InkController(penWidth: 4)
    @State private var annotationDrawing: PKDrawing?
    @State private var scratchDrawing: PKDrawing?
    @State private var loaded = false
    @State private var answeredCount = 0
    @State private var correctCount = 0
    @State private var speechRate: Float = 0.42
    @State private var started = Date.now

    private var tokens: [DisplayToken] { DisplayToken.make(from: passage.tokens) }

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            Group {
                if landscape {
                    HStack(spacing: 0) {
                        passagePane.frame(width: geo.size.width * 0.58)
                        Divider()
                        questionPane
                    }
                } else {
                    VStack(spacing: 0) {
                        passagePane.frame(height: geo.size.height * 0.55)
                        Divider()
                        questionPane
                    }
                }
            }
        }
        .paperBackground()
        .navigationTitle(passage.titleJa)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .onAppear(perform: load)
        .onDisappear {
            Speaker.shared.stop()
            StudyService.addStudyTime(ctx, seconds: Int(Date.now.timeIntervalSince(started)))
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button { Speaker.shared.speak(passage.plainText, rate: speechRate) } label: { Image(systemName: "play.circle") }
            Menu {
                Button("0.75×") { speechRate = 0.34 }
                Button("1×") { speechRate = 0.42 }
                Button("1.25×") { speechRate = 0.5 }
            } label: { Image(systemName: "gauge.with.dots.needle.50percent") }
            Toggle(isOn: $showFurigana) { Text("ふりがな") }.toggleStyle(.button)
            Button { fontSize = max(18, fontSize - 2) } label: { Image(systemName: "textformat.size.smaller") }
            Button { fontSize = min(40, fontSize + 2) } label: { Image(systemName: "textformat.size.larger") }
            Toggle(isOn: $annotating) { Label(lang.t("批注", "Annotate"), systemImage: "pencil.tip.crop.circle") }
                .toggleStyle(.button)
        }
    }

    private var passagePane: some View {
        VStack(spacing: 0) {
            if annotating {
                HStack {
                    ToolPalette(controller: annotationInk, tools: [.pen, .marker, .eraser, .lasso])
                    Spacer()
                    Text(lang.t("批注模式：用 Pencil 画线、圈词、写笔记；关闭后可点词查义", "Annotation on: underline, circle and note with Pencil. Turn off to tap words."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20).padding(.top, 12)
            }
            ScrollView {
                FlowLayout(lineSpacing: fontSize * 0.5) {
                    ForEach(tokens) { t in TokenView(token: t, fontSize: fontSize, showFurigana: showFurigana) }
                }
                .padding(32)
                .overlay {
                    if loaded {
                        InkCanvasView(controller: annotationInk, initialDrawing: annotationDrawing)
                            .allowsHitTesting(annotating)
                    }
                }
            }
            .scrollDisabled(annotating)
        }
    }

    private var questionPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SectionTitle(text: lang.t("问题", "Questions"))
                ForEach(passage.questions) { q in
                    PassageQuestionView(question: q) { ok, answer in
                        answeredCount += 1
                        if ok { correctCount += 1 }
                        StudyService.recordAttempt(ctx, contentID: q.id, source: "reading", correct: ok, userAnswer: answer,
                                                   correctAnswer: q.options[q.answer], tag: "reading", prompt: q.prompt)
                    }
                    .paperCard(padding: 16)
                }
                if answeredCount == passage.questions.count {
                    Label(lang.t("答对 \(correctCount) / \(passage.questions.count)", "\(correctCount) / \(passage.questions.count) correct"),
                          systemImage: "checkmark.seal")
                        .font(.headline).foregroundStyle(Theme.matcha)
                }
                SectionTitle(text: lang.t("草稿纸", "Scratchpad"))
                ZStack {
                    Theme.card
                    if loaded { InkCanvasView(controller: scratchInk, initialDrawing: scratchDrawing) }
                }
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.rule))
                ToolPalette(controller: scratchInk)
            }
            .padding(24)
        }
    }

    private func load() {
        guard !loaded else { return }
        if let d = StudyService.ink(ctx, contentID: passage.id, surface: .annotation) {
            annotationDrawing = try? PKDrawing(data: d.drawingData)
        }
        if let d = StudyService.ink(ctx, contentID: passage.id, surface: .scratchpad) {
            scratchDrawing = try? PKDrawing(data: d.drawingData)
        }
        annotationInk.pencilOnly = pencilOnly
        scratchInk.pencilOnly = pencilOnly
        let id = passage.id
        annotationInk.onDrawingChange = { drawing in
            StudyService.saveInk(ctx, contentID: id, surface: .annotation, data: drawing.dataRepresentation())
        }
        scratchInk.onDrawingChange = { drawing in
            StudyService.saveInk(ctx, contentID: id, surface: .scratchpad, data: drawing.dataRepresentation())
        }
        loaded = true
    }
}
