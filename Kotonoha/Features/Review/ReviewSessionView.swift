import SwiftUI
import SwiftData

/// Runs through due cards one by one: prompt → answer → rate (again / hard / good / easy).
struct ReviewSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var ctx
    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true

    var filterKind: ItemKind? = nil

    @State private var queue: [ReviewCard] = []
    @State private var index = 0
    @State private var revealed = false
    @State private var suggested: Rating?
    @State private var reviewed = 0
    @State private var correct = 0
    @State private var started = Date.now
    @State private var loaded = false
    @State private var ink = InkController()
    @State private var wordInk = WordInk()
    @State private var writeResult: StrokeCheckResult?
    @State private var input: InputMode = .tapped

    private var card: ReviewCard? { queue.indices.contains(index) ? queue[index] : nil }

    var body: some View {
        NavigationStack {
            Group {
                if !loaded {
                    ProgressView()
                } else if let card {
                    VStack(spacing: 0) {
                        ProgressView(value: Double(index), total: Double(max(queue.count, 1)))
                            .tint(Theme.vermilion)
                            .padding(.horizontal, 24).padding(.top, 8)
                        ScrollView {
                            cardBody(card)
                                .frame(maxWidth: 900)
                                .frame(maxWidth: .infinity)
                                .padding(24)
                        }
                        bottomBar(card)
                    }
                } else {
                    summary
                }
            }
            .paperBackground()
            .navigationTitle(lang.t("复习", "Review"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lang.t("结束", "End")) { finish() }
                }
                ToolbarItem(placement: .principal) {
                    if card != nil {
                        Text("\(index + 1) / \(queue.count)").monospacedDigit().foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onAppear(perform: load)
    }

    // MARK: Card content

    @ViewBuilder
    private func cardBody(_ card: ReviewCard) -> some View {
        VStack(spacing: 20) {
            HStack {
                Badge(text: kindTitle(card), color: Theme.color(for: card.kind))
                Badge(text: typeTitle(card.cardType), color: .secondary)
                Spacer()
            }
            switch (card.kind, card.cardType) {
            case (.kana, .writing), (.kanji, .writing):
                writingCard(card)
            case (.vocab, .writing):
                vocabWritingCard(card)
            case (.exercise, _), (.passageQuestion, _):
                mistakeCard(card)
            default:
                flashCard(card)
            }
        }
    }

    @ViewBuilder
    private func flashCard(_ card: ReviewCard) -> some View {
        VStack(spacing: 24) {
            front(card).frame(maxWidth: .infinity).paperCard(padding: 32)
            if revealed {
                back(card).frame(maxWidth: .infinity, alignment: .leading).paperCard(padding: 28)
            }
        }
    }

    @ViewBuilder
    private func front(_ card: ReviewCard) -> some View {
        switch card.kind {
        case .kana:
            if let k = store.kanaItem(card.contentID) {
                Text(k.char).font(Theme.mincho(140))
            }
        case .kanji:
            if let k = store.kanjiItem(card.contentID) {
                Text(k.char).font(Theme.mincho(140))
            }
        case .vocab:
            if let v = store.vocabItem(card.contentID) {
                if card.cardType == .recall {
                    VStack(spacing: 8) {
                        Text(lang.t(v.meaning)).font(.system(size: 40, weight: .semibold, design: .serif))
                        Text(lang.t("说出/写出这个日语单词", "Say or write the Japanese word")).foregroundStyle(.secondary)
                    }
                } else {
                    VStack(spacing: 12) {
                        Text(v.word).font(Theme.mincho(72))
                        Button { Speaker.shared.speak(v.reading) } label: { Image(systemName: "speaker.wave.2.fill").font(.title2) }
                    }
                }
            }
        case .grammar:
            if let g = store.grammarItem(card.contentID) {
                VStack(spacing: 14) {
                    Text(g.pattern).font(Theme.minchoBold(40))
                    if let ex = g.examples.first { Text(ex.ja).font(Theme.mincho(26)) }
                    Text(lang.t("这个句型是什么意思？", "What does this pattern mean?")).foregroundStyle(.secondary)
                }
            }
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private func back(_ card: ReviewCard) -> some View {
        switch card.kind {
        case .kana:
            if let k = store.kanaItem(card.contentID) {
                HStack(spacing: 20) {
                    Text(k.romaji).font(.system(size: 54, weight: .semibold, design: .rounded))
                    Button { Speaker.shared.speak(k.char) } label: { Image(systemName: "speaker.wave.2.fill").font(.title2) }
                    Spacer()
                }
            }
        case .kanji:
            if let k = store.kanjiItem(card.contentID) { KanjiDetailBlock(kanji: k) }
        case .vocab:
            if let v = store.vocabItem(card.contentID) { VocabDetailBlock(vocab: v) }
        case .grammar:
            if let g = store.grammarItem(card.contentID) { GrammarDetailBlock(grammar: g) }
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private func writingCard(_ card: ReviewCard) -> some View {
        let strokes: StrokeSet = card.kind == .kana ? (store.kanaItem(card.contentID)?.strokes ?? []) : (store.kanjiItem(card.contentID)?.strokes ?? [])
        VStack(spacing: 16) {
            Group {
                if card.kind == .kana, let k = store.kanaItem(card.contentID) {
                    VStack(spacing: 6) {
                        Text(lang.t("写出 \(k.script == "hiragana" ? "平假名" : "片假名")", "Write the \(k.script)"))
                            .foregroundStyle(.secondary)
                        Text(k.romaji).font(.system(size: 48, weight: .semibold, design: .rounded))
                    }
                } else if let k = store.kanjiItem(card.contentID) {
                    VStack(spacing: 6) {
                        Text(lang.t("写出这个汉字", "Write this kanji")).foregroundStyle(.secondary)
                        Text(lang.t(k.meaning)).font(.title.weight(.semibold))
                        Text((k.kunyomi + k.onyomi).prefix(3).joined(separator: "・")).foregroundStyle(.secondary)
                        if let c = k.compounds.first {
                            Text(c.word.replacingOccurrences(of: k.char, with: "＿") + "（\(c.reading)）")
                                .font(Theme.mincho(24))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .paperCard()

            WritingPad(strokes: strokes, showModel: false, reveal: revealed,
                       highlightStroke: writeResult?.firstBadStroke, controller: ink)
                .frame(maxWidth: 440, maxHeight: 440)

            if let writeResult {
                Label(writeResult.message(lang), systemImage: writeResult.isCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(writeResult.isCorrect ? Theme.matcha : Theme.vermilion)
                    .font(.headline)
            }
            ToolPalette(controller: ink)
        }
    }

    @ViewBuilder
    private func vocabWritingCard(_ card: ReviewCard) -> some View {
        if let v = store.vocabItem(card.contentID) {
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text(lang.t("写出这个单词", "Write this word")).foregroundStyle(.secondary)
                    Text(lang.t(v.meaning)).font(.title.weight(.semibold)).multilineTextAlignment(.center)
                    Text(v.reading).font(Theme.mincho(30))
                    Button { Speaker.shared.speak(v.reading) } label: { Image(systemName: "speaker.wave.2.fill") }
                }
                .frame(maxWidth: .infinity)
                .paperCard()

                WordWritingView(ink: wordInk, showModel: false, reveal: revealed)
                if let msg = wordInk.message(lang) {
                    Label(msg, systemImage: wordInk.allCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(wordInk.allCorrect ? Theme.matcha : Theme.vermilion)
                        .font(.headline)
                }
                if revealed {
                    Text(v.word).font(Theme.mincho(44))
                }
                WordToolBar(ink: wordInk)
            }
            .onAppear { wordInk.configure(word: v.word, store: store, pencilOnly: pencilOnly) }
            .id(card.key)
        }
    }

    @ViewBuilder
    private func mistakeCard(_ card: ReviewCard) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(lang.t("错题本复习", "Mistake notebook review"), systemImage: "bookmark.fill")
                .foregroundStyle(Theme.vermilion)
            if let ex = store.exercise(card.contentID) {
                ExerciseQuestionView(exercise: ex) { ok, answer, mode in
                    input = mode
                    suggested = ok ? .good : .again
                    revealed = true
                    StudyService.recordAttempt(ctx, contentID: ex.id, source: "review", correct: ok, userAnswer: answer,
                                               correctAnswer: ex.correctAnswerText, tag: ex.tag, prompt: ex.prompt)
                }
                .id(card.key)
            } else if let pq = store.passageQuestion(card.contentID) {
                let passage = pq.0
                let q = pq.1
                DisclosureGroup(lang.t("原文：", "Passage: ") + passage.titleJa) {
                    Text(passage.plainText).font(Theme.mincho(20)).padding(.top, 8)
                }
                PassageQuestionView(question: q) { ok, answer in
                    input = .tapped
                    suggested = ok ? .good : .again
                    revealed = true
                    StudyService.recordAttempt(ctx, contentID: q.id, source: "review", correct: ok, userAnswer: answer,
                                               correctAnswer: q.options[q.answer], tag: "reading", prompt: q.prompt)
                }
                .id(card.key)
            } else if let sentence = store.sentence(card.contentID) {
                let ps = PracticeSentence(sentence)
                Text(lang.t(ps.meaning)).font(.system(size: 26, weight: .semibold, design: .serif))
                if ps.canReorder {
                    SentenceOrderView(sentence: ps) { ok, answer in
                        input = .tapped
                        suggested = ok ? .good : .again
                        revealed = true
                        StudyService.recordAttempt(ctx, contentID: ps.contentID, source: "review", correct: ok, userAnswer: answer,
                                                   correctAnswer: ps.ja, tag: ps.tag, prompt: lang.t(ps.meaning))
                    }
                    .id(card.key)
                } else {
                    SentenceWriteView(sentence: ps) { ok, answer in
                        input = .selfGraded
                        suggested = ok ? .good : .again
                        revealed = true
                        StudyService.recordAttempt(ctx, contentID: ps.contentID, source: "review", correct: ok, userAnswer: answer,
                                                   correctAnswer: ps.ja, tag: ps.tag, prompt: lang.t(ps.meaning))
                    }
                    .id(card.key)
                }
            }
        }
        .paperCard()
    }

    // MARK: Bottom bar

    @ViewBuilder
    private func bottomBar(_ card: ReviewCard) -> some View {
        HStack(spacing: 12) {
            if !revealed {
                if card.cardType == .writing {
                    Button(lang.t("显示答案", "Show answer")) { revealed = true; input = .handwritten }
                        .buttonStyle(SecondaryButtonStyle())
                    Button(lang.t("检查书写", "Check writing")) { checkWriting(card) }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(card.kind == .vocab ? !wordInk.hasInk : ink.strokeCount == 0)
                } else if card.cardType == .mistake && (card.kind == .exercise || card.kind == .passageQuestion) {
                    Text(lang.t("先作答，再评分", "Answer first, then rate")).foregroundStyle(.secondary)
                } else {
                    Button(lang.t("显示答案", "Show answer")) { revealed = true }
                        .buttonStyle(PrimaryButtonStyle())
                        .keyboardShortcut(.space, modifiers: [])
                }
            } else {
                let s = StudyService.scheduler(ctx)
                ForEach(Rating.allCases) { r in
                    Button { rate(r) } label: {
                        VStack(spacing: 2) {
                            Text(ratingTitle(r)).font(.headline)
                            Text(s.previewLabel(state: card.state, stability: card.stability, difficulty: card.difficulty,
                                                lastReview: card.lastReview, rating: r, language: lang))
                                .font(.caption).monospacedDigit()
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(ratingColor(r).opacity(suggested == r ? 0.32 : 0.14), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(suggested == r ? ratingColor(r) : .clear, lineWidth: 2))
                        .foregroundStyle(ratingColor(r))
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(KeyEquivalent(Character("\(r.rawValue)")), modifiers: [])
                }
            }
        }
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24).padding(.vertical, 14)
        .background(.bar)
    }

    private var summary: some View {
        VStack(spacing: 20) {
            Image(systemName: reviewed > 0 ? "checkmark.seal.fill" : "cup.and.saucer")
                .font(.system(size: 64)).foregroundStyle(Theme.matcha)
            Text(reviewed > 0 ? lang.t("本轮复习完成", "Session complete") : lang.t("现在没有到期的卡片", "Nothing due right now"))
                .font(.title.weight(.semibold))
            if reviewed > 0 {
                Text(lang.t("复习 \(reviewed) 张 · 正确率 \(Int(Double(correct) / Double(reviewed) * 100))%",
                            "\(reviewed) cards · \(Int(Double(correct) / Double(reviewed) * 100))% correct"))
                    .foregroundStyle(.secondary)
            }
            HStack {
                let more = StudyService.dueCount(ctx)
                if more > 0 {
                    Button(lang.t("继续（还有 \(more) 张）", "Continue (\(more) more)")) { load() }
                        .buttonStyle(SecondaryButtonStyle())
                }
                Button(lang.t("完成", "Done")) { finish() }.buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(40)
    }

    // MARK: Logic

    private func load() {
        var cards = StudyService.dueCards(ctx)
        if let filterKind { cards = cards.filter { $0.kind == filterKind } }
        queue = cards
        index = 0
        resetCard()
        loaded = true
        ink.pencilOnly = pencilOnly
        ink.penWidth = 9
    }

    private func checkWriting(_ card: ReviewCard) {
        if card.kind == .vocab {
            let ok = wordInk.check()
            input = .handwritten
            suggested = ok ? .good : (wordInk.score > 0.6 ? .hard : .again)
            revealed = true
            return
        }
        let strokes = card.kind == .kana ? (store.kanaItem(card.contentID)?.strokes ?? []) : (store.kanjiItem(card.contentID)?.strokes ?? [])
        let r = StrokeChecker.check(drawing: ink.drawing, box: ink.canvasBounds, reference: strokes)
        writeResult = r
        input = .handwritten
        suggested = r.isCorrect ? .good : (r.score > 0.6 ? .hard : .again)
        revealed = true
    }

    private func rate(_ r: Rating) {
        guard let card else { return }
        StudyService.answer(ctx, card: card, rating: r, input: input)
        reviewed += 1
        if r != .again { correct += 1 }
        index += 1
        resetCard()
    }

    private func resetCard() {
        revealed = false
        suggested = nil
        writeResult = nil
        input = .tapped
        ink.clear()
    }

    private func finish() {
        StudyService.addStudyTime(ctx, seconds: Int(Date.now.timeIntervalSince(started)))
        dismiss()
    }

    private func kindTitle(_ c: ReviewCard) -> String {
        switch c.kind {
        case .kana: return lang.t("假名", "Kana")
        case .kanji: return lang.t("汉字", "Kanji")
        case .vocab: return lang.t("词汇", "Vocab")
        case .grammar: return lang.t("语法", "Grammar")
        case .exercise, .passageQuestion: return lang.t("错题", "Mistake")
        }
    }

    private func typeTitle(_ t: CardType) -> String {
        switch t {
        case .recognition: return lang.t("认读", "Recognize")
        case .recall: return lang.t("回想", "Recall")
        case .writing: return lang.t("书写", "Write")
        case .mistake: return lang.t("重做", "Retry")
        }
    }

    private func ratingTitle(_ r: Rating) -> String {
        switch r {
        case .again: return lang.t("忘了", "Again")
        case .hard: return lang.t("困难", "Hard")
        case .good: return lang.t("记得", "Good")
        case .easy: return lang.t("简单", "Easy")
        }
    }

    private func ratingColor(_ r: Rating) -> Color {
        switch r {
        case .again: return Theme.vermilion
        case .hard: return Theme.gold
        case .good: return Theme.matcha
        case .easy: return Theme.indigo
        }
    }
}
