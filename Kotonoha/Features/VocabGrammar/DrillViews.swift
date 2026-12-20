import SwiftUI
import SwiftData

// MARK: - Modes and requests

/// Word drills: 临摹 / 默写 / 翻译 / 看翻译写词语.
enum VocabDrillMode: String, CaseIterable, Identifiable {
    case copy, dictation, translate, produce
    var id: String { rawValue }

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .copy: return lang.t("临摹", "Copy")
        case .dictation: return lang.t("默写（听写）", "Dictation")
        case .translate: return lang.t("翻译（日→中）", "Translate (JA→ZH)")
        case .produce: return lang.t("看翻译写词语", "Write from meaning")
        }
    }

    func subtitle(_ lang: AppLanguage) -> String {
        switch self {
        case .copy: return lang.t("看着单词照着写，系统逐笔检查", "Copy the word; every stroke is checked")
        case .dictation: return lang.t("只听读音、看假名，凭记忆写出汉字", "Hear it, then write it from memory")
        case .translate: return lang.t("看日语单词，选出正确的中文意思", "Pick the right meaning")
        case .produce: return lang.t("看中文意思，手写或键盘写出日语", "See the meaning, write the Japanese")
        }
    }

    var icon: String {
        switch self {
        case .copy: return "pencil.and.outline"
        case .dictation: return "ear"
        case .translate: return "character.book.closed"
        case .produce: return "square.and.pencil"
        }
    }
}

/// Sentence drills: 排序 / 日译中 / 看中文写句子.
enum SentenceDrillMode: String, CaseIterable, Identifiable {
    case order, jaToZh, zhToJa
    var id: String { rawValue }

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .order: return lang.t("句子排序", "Word order")
        case .jaToZh: return lang.t("翻译句子（日→中）", "Translate (JA→ZH)")
        case .zhToJa: return lang.t("看中文写句子", "Write the sentence")
        }
    }

    func subtitle(_ lang: AppLanguage) -> String {
        switch self {
        case .order: return lang.t("把词块排成正确的日语句子，练语序和助词", "Put the chunks in order: word order and particles")
        case .jaToZh: return lang.t("读日语句子并翻译，对照参考译文自评", "Translate, then compare with the reference")
        case .zhToJa: return lang.t("看中文，手写或键盘写出日语句子，练搭配和语法", "Write the Japanese: collocations and grammar")
        }
    }

    var icon: String {
        switch self {
        case .order: return "rectangle.3.group"
        case .jaToZh: return "text.bubble"
        case .zhToJa: return "pencil.line"
        }
    }
}

struct VocabDrillRequest: Identifiable {
    let id = UUID()
    let mode: VocabDrillMode
    let title: String
    let items: [VocabItem]
}

struct SentenceDrillRequest: Identifiable {
    let id = UUID()
    let mode: SentenceDrillMode
    let title: String
    let items: [PracticeSentence]
}

private func hiragana(_ s: String) -> String {
    s.applyingTransform(.hiraganaToKatakana, reverse: true) ?? s
}

// MARK: - Practice hub (the 练习 pane)

struct PracticeHubView: View {
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang

    /// "learned", "N5"…"N1", or "scene:<id>"
    @State private var wordSource = "learned"
    /// "scene:all", "scene:<id>", "grammar:N5", "grammar:N4", "grammar:all"
    @State private var sentenceSource = "scene:all"
    @State private var count = 20
    @State private var vocabRequest: VocabDrillRequest?
    @State private var sentenceRequest: SentenceDrillRequest?
    @State private var exerciseSet: VocabGrammarView.ExerciseSet?
    @State private var grammarLevel = "N5"
    @State private var notice: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                wordSection
                sentenceSection
                grammarSection
            }
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .fullScreenCover(item: $vocabRequest) { r in VocabDrillSession(request: r) }
        .fullScreenCover(item: $sentenceRequest) { r in SentenceDrillSession(request: r) }
        .fullScreenCover(item: $exerciseSet) { set in ExerciseSessionView(title: set.title, exercises: set.items) }
        .alert(notice ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    // Words

    private var wordSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: lang.t("单词练习", "Word drills"))
            HStack(spacing: 12) {
                Text(lang.t("词库", "Words")).foregroundStyle(.secondary)
                Picker("", selection: $wordSource) {
                    Text(lang.t("我已学的单词", "Words I've learned")).tag("learned")
                    ForEach(ContentStore.levels, id: \.self) { l in Text("JLPT \(l)").tag(l) }
                    Divider()
                    ForEach(store.scenes) { s in Text(lang.t(s.title)).tag("scene:\(s.id)") }
                }
                .pickerStyle(.menu)
                Spacer()
                Picker("", selection: $count) {
                    ForEach([10, 20, 30], id: \.self) { n in Text(lang.t("\(n) 个", "\(n)")).tag(n) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 14)], spacing: 14) {
                ForEach(VocabDrillMode.allCases) { m in
                    DrillCard(icon: m.icon, title: m.title(lang), subtitle: m.subtitle(lang), color: Theme.matcha) {
                        startWords(m)
                    }
                }
            }
        }
        .paperCard()
    }

    private func wordPool() -> [VocabItem] {
        if wordSource == "learned" {
            let ids = StudyService.introducedIDs(ctx, kind: .vocab)
            return store.vocab.filter { ids.contains($0.id) }
        } else if wordSource.hasPrefix("scene:") {
            return store.vocab(scene: String(wordSource.dropFirst(6)))
        } else {
            return store.vocab(level: wordSource)
        }
    }

    private func sourceTitle() -> String {
        if wordSource == "learned" { return lang.t("已学单词", "Learned words") }
        if wordSource.hasPrefix("scene:"), let s = store.scene(String(wordSource.dropFirst(6))) { return lang.t(s.title) }
        return wordSource
    }

    private func startWords(_ m: VocabDrillMode) {
        let pool = wordPool()
        guard !pool.isEmpty else {
            notice = lang.t("还没有已学的单词。先在「今日」学几个新词，或者换成某个级别/场景。",
                            "No learned words yet. Learn some on Today, or pick a level or scene.")
            return
        }
        vocabRequest = VocabDrillRequest(mode: m, title: "\(m.title(lang)) · \(sourceTitle())",
                                         items: Array(pool.shuffled().prefix(count)))
    }

    // Sentences

    private var sentenceSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: lang.t("句子练习", "Sentence drills"))
            HStack(spacing: 12) {
                Text(lang.t("句子来源", "Sentences")).foregroundStyle(.secondary)
                Picker("", selection: $sentenceSource) {
                    Text(lang.t("全部场景句子（\(store.sentences.count)）", "All scene sentences (\(store.sentences.count))")).tag("scene:all")
                    ForEach(store.scenes.filter { !store.sentences(scene: $0.id).isEmpty }) { s in
                        Text(lang.t(s.title)).tag("scene:\(s.id)")
                    }
                    Divider()
                    Text(lang.t("语法例句 N5", "Grammar examples N5")).tag("grammar:N5")
                    Text(lang.t("语法例句 N4", "Grammar examples N4")).tag("grammar:N4")
                    Text(lang.t("全部语法例句", "All grammar examples")).tag("grammar:all")
                }
                .pickerStyle(.menu)
                Spacer()
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 14)], spacing: 14) {
                ForEach(SentenceDrillMode.allCases) { m in
                    DrillCard(icon: m.icon, title: m.title(lang), subtitle: m.subtitle(lang), color: Theme.indigo) {
                        startSentences(m)
                    }
                }
            }
        }
        .paperCard()
    }

    private func sentencePool() -> [PracticeSentence] {
        if sentenceSource.hasPrefix("grammar:") {
            return store.grammarSentences(level: String(sentenceSource.dropFirst(8)))
        }
        let scene = String(sentenceSource.dropFirst(6))
        let list = scene == "all" ? store.sentences : store.sentences(scene: scene)
        return list.map { PracticeSentence($0) }
    }

    private func startSentences(_ m: SentenceDrillMode) {
        var pool = sentencePool()
        if m == .order { pool = pool.filter(\.canReorder) }
        guard !pool.isEmpty else {
            notice = lang.t("这个来源里没有可用的句子。", "No sentences available here.")
            return
        }
        sentenceRequest = SentenceDrillRequest(mode: m, title: m.title(lang), items: Array(pool.shuffled().prefix(min(count, 15))))
    }

    // Grammar

    private var grammarSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: lang.t("语法选择题", "Grammar quiz"))
            HStack {
                Picker("", selection: $grammarLevel) {
                    Text("N5").tag("N5")
                    Text("N4").tag("N4")
                    Text(lang.t("全部", "All")).tag("all")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 260)
                Spacer()
                Button(lang.t("开始 12 题", "Start 12 questions")) {
                    let ids = Set(store.grammar.filter { grammarLevel == "all" || $0.level == grammarLevel }.map(\.id))
                    let items = store.exercises.filter { ids.contains($0.grammarRef ?? "") }.shuffled().prefix(12)
                    exerciseSet = VocabGrammarView.ExerciseSet(title: lang.t("语法练习", "Grammar practice") + " · " + grammarLevel,
                                                               items: Array(items))
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .paperCard()
    }
}

struct DrillCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                    .frame(width: 44, height: 44)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.rule))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Scenes

struct SceneGridView: View {
    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                ForEach(store.scenes) { s in
                    NavigationLink(value: s) {
                        HStack(spacing: 14) {
                            Image(systemName: s.icon)
                                .font(.title2)
                                .foregroundStyle(Theme.vermilion)
                                .frame(width: 44, height: 44)
                                .background(Theme.vermilion.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.t(s.title)).font(.headline)
                                Text(lang.t("\(s.vocab.count) 词 · \(store.sentences(scene: s.id).count) 句",
                                            "\(s.vocab.count) words · \(store.sentences(scene: s.id).count) sentences"))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.rule))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
        }
    }
}

struct SceneDetailView: View {
    let scene: SceneInfo
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @State private var selected: VocabItem?
    @State private var vocabRequest: VocabDrillRequest?
    @State private var sentenceRequest: SentenceDrillRequest?
    @State private var added = false

    var body: some View {
        let words = store.vocab(scene: scene.id)
        let sentences = store.sentences(scene: scene.id).map { PracticeSentence($0) }
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(VocabDrillMode.allCases) { m in
                            Button(m.title(lang)) {
                                vocabRequest = VocabDrillRequest(mode: m, title: "\(m.title(lang)) · \(lang.t(scene.title))",
                                                                 items: Array(words.shuffled().prefix(20)))
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                        if !sentences.isEmpty {
                            ForEach(SentenceDrillMode.allCases) { m in
                                Button(m.title(lang)) {
                                    var pool = sentences
                                    if m == .order { pool = pool.filter(\.canReorder) }
                                    sentenceRequest = SentenceDrillRequest(mode: m, title: "\(m.title(lang)) · \(lang.t(scene.title))",
                                                                           items: pool.shuffled())
                                }
                                .buttonStyle(SecondaryButtonStyle())
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                Button(added ? lang.t("已全部加入复习", "All added to reviews") : lang.t("把这个场景的单词全部加入复习（\(words.count)）", "Add all \(words.count) words to reviews")) {
                    StudyService.introduce(ctx, contentIDs: words.map(\.id), kind: .vocab)
                    added = true
                }
                .disabled(added)
            }
            .listRowBackground(Theme.card)

            Section(lang.t("单词", "Words")) {
                ForEach(words) { v in
                    Button { selected = v } label: {
                        HStack(spacing: 16) {
                            Text(v.word).font(Theme.mincho(22)).frame(minWidth: 110, alignment: .leading)
                            Text(v.reading).foregroundStyle(.secondary).frame(minWidth: 120, alignment: .leading)
                            Badge(text: v.level, color: Theme.gold)
                            Spacer()
                            Text(lang.t(v.meaning)).lineLimit(1)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .listRowBackground(Theme.card)

            if !sentences.isEmpty {
                Section(lang.t("场景例句", "Sentences")) {
                    ForEach(sentences) { s in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(s.ja).font(Theme.mincho(20))
                                Button { Speaker.shared.speak(s.ja) } label: { Image(systemName: "speaker.wave.2") }
                                    .buttonStyle(.borderless)
                            }
                            Text(lang.t(s.meaning)).foregroundStyle(.secondary)
                            Text(lang.t("搭配：", "Focus: ") + s.focus).font(.caption).foregroundStyle(Theme.indigo)
                        }
                    }
                }
                .listRowBackground(Theme.card)
            }
        }
        .scrollContentBackground(.hidden)
        .paperBackground()
        .navigationTitle(lang.t(scene.title))
        .sheet(item: $selected) { v in VocabPracticeSheet(vocab: v) }
        .fullScreenCover(item: $vocabRequest) { r in VocabDrillSession(request: r) }
        .fullScreenCover(item: $sentenceRequest) { r in SentenceDrillSession(request: r) }
        .onAppear {
            let ids = StudyService.introducedIDs(ctx, kind: .vocab)
            added = !words.isEmpty && words.allSatisfy { ids.contains($0.id) }
        }
    }
}

// MARK: - Word drill session

struct VocabDrillSession: View {
    let request: VocabDrillRequest
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang

    @State private var items: [VocabItem] = []
    @State private var index = 0
    @State private var result: Bool?
    @State private var correct = 0
    @State private var wrong: [VocabItem] = []
    @State private var started = Date.now
    @State private var done = false

    var body: some View {
        NavigationStack {
            Group {
                if done {
                    summary
                } else if index < items.count {
                    ScrollView {
                        VStack(spacing: 20) {
                            ProgressView(value: Double(index), total: Double(max(items.count, 1))).tint(Theme.matcha)
                            VocabDrillCard(vocab: items[index], mode: request.mode) { ok, answer in
                                result = ok
                                if ok { correct += 1 } else { wrong.append(items[index]) }
                                record(items[index], ok: ok, answer: answer)
                            }
                            .id(items[index].id)
                            if result != nil {
                                Button(index + 1 < items.count ? lang.t("下一个", "Next") : lang.t("完成", "Finish")) { next() }
                                    .buttonStyle(PrimaryButtonStyle())
                                    .keyboardShortcut(.return, modifiers: [])
                            }
                        }
                        .frame(maxWidth: 860)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                    }
                } else {
                    ProgressView()
                }
            }
            .paperBackground()
            .navigationTitle(request.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(lang.t("结束", "End")) { finish() } }
                ToolbarItem(placement: .primaryAction) {
                    Text("\(min(index + 1, items.count)) / \(items.count)").monospacedDigit().foregroundStyle(.secondary)
                }
            }
        }
        .onAppear {
            if items.isEmpty { items = request.items; started = .now }
        }
    }

    private var summary: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 60)).foregroundStyle(Theme.matcha)
                Text(lang.t("完成！正确 \(correct) / \(items.count)", "Done! \(correct) / \(items.count) correct"))
                    .font(.title.weight(.semibold))
                if !wrong.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(text: lang.t("需要再练的词（已加入错题本）", "Words to revisit (added to mistakes)"))
                        ForEach(wrong) { v in
                            HStack {
                                Text(v.word).font(Theme.mincho(22))
                                Text(v.reading).foregroundStyle(.secondary)
                                Spacer()
                                Text(lang.t(v.meaning)).lineLimit(1)
                            }
                        }
                    }
                    .paperCard()
                }
                HStack(spacing: 14) {
                    if !wrong.isEmpty {
                        Button(lang.t("只练错的词", "Retry mistakes")) { restart(with: wrong) }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    Button(lang.t("再来一轮", "Again")) { restart(with: items.shuffled()) }
                        .buttonStyle(SecondaryButtonStyle())
                    Button(lang.t("完成", "Done")) { dismiss() }
                        .buttonStyle(PrimaryButtonStyle())
                }
            }
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
            .padding(32)
        }
    }

    private func record(_ v: VocabItem, ok: Bool, answer: String) {
        if request.mode == .copy {
            StudyService.logPractice(ctx, contentID: v.id, correct: ok)
        } else {
            StudyService.recordAttempt(ctx, contentID: v.id, source: "drill", correct: ok, userAnswer: answer,
                                       correctAnswer: "\(v.word)（\(v.reading)）", tag: "vocab", prompt: lang.t(v.meaning))
        }
    }

    private func next() {
        result = nil
        if index + 1 < items.count { index += 1 } else { finish() }
    }

    private func finish() {
        StudyService.addStudyTime(ctx, seconds: Int(Date.now.timeIntervalSince(started)))
        started = .now
        if index == 0 && result == nil && correct == 0 && wrong.isEmpty { dismiss(); return }
        done = true
    }

    private func restart(with list: [VocabItem]) {
        items = list
        index = 0
        correct = 0
        wrong = []
        result = nil
        done = false
        started = .now
    }
}

/// One word in a drill. Calls `onAnswer` once with (correct, what the user answered).
struct VocabDrillCard: View {
    let vocab: VocabItem
    let mode: VocabDrillMode
    var onAnswer: (Bool, String) -> Void

    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @State private var ink = WordInk()
    @State private var keyboard = false
    @State private var typed = ""
    @State private var options: [String] = []
    @State private var chosen: Int?
    @State private var answer: Bool?
    @State private var reveal = false
    @State private var showReading = false

    private var meaningText: String { lang.t(vocab.meaning) }
    private var canWrite: Bool { !ink.writableCells.isEmpty }

    var body: some View {
        VStack(spacing: 18) {
            prompt.frame(maxWidth: .infinity).paperCard(padding: 28)
            VStack(spacing: 14) {
                if mode == .translate {
                    choices
                } else {
                    writingArea
                }
                if let answer { feedback(answer) }
            }
            .paperCard()
        }
        .onAppear(perform: setUp)
    }

    // Prompt

    @ViewBuilder private var prompt: some View {
        switch mode {
        case .copy:
            VStack(spacing: 8) {
                Text(vocab.word).font(Theme.mincho(64))
                HStack {
                    Text(vocab.reading).font(.title3).foregroundStyle(.secondary)
                    speaker
                }
                Text(meaningText).font(.headline)
            }
        case .dictation:
            VStack(spacing: 10) {
                Button { Speaker.shared.speak(vocab.reading) } label: {
                    Image(systemName: "speaker.wave.3.fill").font(.system(size: 44))
                }
                .buttonStyle(.borderless)
                Text(vocab.reading).font(Theme.mincho(36))
                Text(meaningText).foregroundStyle(.secondary)
                Text(lang.t("凭记忆写出这个词（不看字形）", "Write this word from memory"))
                    .font(.caption).foregroundStyle(.secondary)
            }
        case .translate:
            VStack(spacing: 8) {
                Text(vocab.word).font(Theme.mincho(64))
                HStack {
                    if answer != nil { Text(vocab.reading).font(.title3).foregroundStyle(.secondary) }
                    speaker
                }
                Text(lang.t("这个词是什么意思？", "What does this mean?")).foregroundStyle(.secondary)
            }
        case .produce:
            VStack(spacing: 10) {
                Text(meaningText).font(.system(size: 38, weight: .semibold, design: .serif))
                    .multilineTextAlignment(.center)
                if showReading || answer != nil {
                    Text(vocab.reading).font(.title3).foregroundStyle(.secondary)
                } else {
                    Button(lang.t("提示：看读音", "Hint: reading")) { showReading = true }
                        .buttonStyle(.borderless)
                }
                Text(lang.t("写出对应的日语单词", "Write the Japanese word")).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var speaker: some View {
        Button { Speaker.shared.speak(vocab.reading) } label: { Image(systemName: "speaker.wave.2.fill") }
            .buttonStyle(.borderless)
    }

    // Translate

    private var choices: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 12)], spacing: 12) {
            ForEach(options.indices, id: \.self) { i in
                Button {
                    guard answer == nil else { return }
                    chosen = i
                    let ok = options[i] == meaningText
                    answer = ok
                    onAnswer(ok, options[i])
                } label: {
                    Text(options[i])
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .padding(10)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(optionColor(i).opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(optionColor(i).opacity(0.6)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func optionColor(_ i: Int) -> Color {
        guard answer != nil else { return .secondary }
        if options[i] == meaningText { return Theme.matcha }
        if i == chosen { return Theme.vermilion }
        return .secondary
    }

    // Writing

    @ViewBuilder private var writingArea: some View {
        if mode == .produce {
            Picker("", selection: $keyboard) {
                Text(lang.t("手写", "Handwrite")).tag(false)
                Text(lang.t("键盘", "Keyboard")).tag(true)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 300)
            .disabled(answer != nil || !canWrite)
        }
        if keyboard {
            HStack {
                TextField(lang.t("输入单词（汉字或假名都可以）", "Type the word (kanji or kana)"), text: $typed)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(Theme.mincho(26))
                    .padding(12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.rule))
                    .onSubmit(checkTyped)
                Button(lang.t("检查", "Check"), action: checkTyped)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(typed.isEmpty || answer != nil)
            }
        } else {
            WordWritingView(ink: ink, showModel: mode == .copy, reveal: reveal, maxCell: 170)
            if let msg = ink.message(lang) {
                Text(msg).font(.subheadline).foregroundStyle(ink.allCorrect ? Theme.matcha : Theme.vermilion)
            }
            HStack {
                WordToolBar(ink: ink)
                Spacer()
                if mode != .copy && answer == nil {
                    Button(lang.t("不会，看答案", "Show answer")) {
                        reveal = true
                        answer = false
                        onAnswer(false, "?")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                Button(lang.t("检查", "Check")) {
                    let ok = ink.check()
                    reveal = true
                    if answer == nil {
                        answer = ok
                        onAnswer(ok, ok ? vocab.word : "✍︎")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!ink.hasInk || answer != nil)
            }
        }
    }

    private func checkTyped() {
        guard answer == nil, !typed.isEmpty else { return }
        let t = hiragana(typed.trimmingCharacters(in: .whitespaces))
        let ok = t == hiragana(vocab.word) || t == hiragana(vocab.reading)
        answer = ok
        onAnswer(ok, typed)
    }

    @ViewBuilder private func feedback(_ ok: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(ok ? lang.t("正确！", "Correct!") : lang.t("再记一下：", "Remember: "),
                  systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(ok ? Theme.matcha : Theme.vermilion)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(vocab.word).font(Theme.mincho(30))
                Text(vocab.reading).foregroundStyle(.secondary)
                Text(meaningText)
            }
            if let note = vocab.note { Text(lang.t(note)).font(.subheadline).foregroundStyle(.secondary) }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background((ok ? Theme.matcha : Theme.vermilion).opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }

    private func setUp() {
        ink.configure(word: vocab.word, store: store, pencilOnly: pencilOnly)
        if !canWrite && mode != .translate { keyboard = true }
        if mode == .dictation { Speaker.shared.speak(vocab.reading) }
        if mode == .translate {
            let pool = store.vocab(level: vocab.level).isEmpty ? store.vocab : store.vocab(level: vocab.level)
            var seen: Set<String> = [meaningText]
            var opts = [meaningText]
            for v in pool.shuffled() {
                let m = lang.t(v.meaning)
                if m.isEmpty || seen.contains(m) { continue }
                seen.insert(m)
                opts.append(m)
                if opts.count == 4 { break }
            }
            options = opts.shuffled()
        }
    }
}

// MARK: - Sentence drill session

struct SentenceDrillSession: View {
    let request: SentenceDrillRequest
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang

    @State private var index = 0
    @State private var answered = false
    @State private var correct = 0
    @State private var wrong: [PracticeSentence] = []
    @State private var started = Date.now
    @State private var done = false

    var body: some View {
        NavigationStack {
            Group {
                if done {
                    summary
                } else if index < request.items.count {
                    let s = request.items[index]
                    ScrollView {
                        VStack(spacing: 20) {
                            ProgressView(value: Double(index), total: Double(max(request.items.count, 1))).tint(Theme.indigo)
                            SentenceDrillCard(sentence: s, mode: request.mode) { ok, answer in
                                answered = true
                                if ok { correct += 1 } else { wrong.append(s) }
                                StudyService.recordAttempt(ctx, contentID: s.contentID, source: "sentence", correct: ok,
                                                           userAnswer: answer, correctAnswer: s.ja, tag: s.tag,
                                                           prompt: lang.t(s.meaning))
                            }
                            .id(s.id)
                            if answered {
                                Button(index + 1 < request.items.count ? lang.t("下一句", "Next") : lang.t("完成", "Finish")) { next() }
                                    .buttonStyle(PrimaryButtonStyle())
                            }
                        }
                        .frame(maxWidth: 900)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                    }
                } else {
                    ProgressView()
                }
            }
            .paperBackground()
            .navigationTitle(request.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(lang.t("结束", "End")) { finish() } }
                ToolbarItem(placement: .primaryAction) {
                    Text("\(min(index + 1, request.items.count)) / \(request.items.count)").monospacedDigit().foregroundStyle(.secondary)
                }
            }
        }
    }

    private var summary: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 60)).foregroundStyle(Theme.indigo)
                Text(lang.t("完成！正确 \(correct) / \(correct + wrong.count)", "Done! \(correct) / \(correct + wrong.count) correct"))
                    .font(.title.weight(.semibold))
                if !wrong.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(text: lang.t("需要再练的句子（已加入错题本）", "Sentences to revisit (added to mistakes)"))
                        ForEach(wrong) { s in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.ja).font(Theme.mincho(20))
                                Text(lang.t(s.meaning)).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .paperCard()
                }
                Button(lang.t("完成", "Done")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
            }
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .padding(32)
        }
    }

    private func next() {
        answered = false
        if index + 1 < request.items.count { index += 1 } else { finish() }
    }

    private func finish() {
        StudyService.addStudyTime(ctx, seconds: Int(Date.now.timeIntervalSince(started)))
        started = .now
        if correct == 0 && wrong.isEmpty { dismiss(); return }
        done = true
    }
}

/// One sentence in a drill. Calls `onAnswer` once with (correct, what the user answered).
struct SentenceDrillCard: View {
    let sentence: PracticeSentence
    let mode: SentenceDrillMode
    var onAnswer: (Bool, String) -> Void

    @Environment(\.appLanguage) private var lang
    @State private var showFocus = false

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                if mode == .jaToZh {
                    HStack {
                        Text(sentence.ja).font(Theme.mincho(30)).multilineTextAlignment(.center)
                        Button { Speaker.shared.speak(sentence.ja) } label: { Image(systemName: "speaker.wave.2.fill") }
                            .buttonStyle(.borderless)
                    }
                    Text(lang.t("把这句话翻译成中文", "Translate this sentence")).font(.caption).foregroundStyle(.secondary)
                } else {
                    Text(lang.t(sentence.meaning)).font(.system(size: 30, weight: .semibold, design: .serif))
                        .multilineTextAlignment(.center)
                    Text(mode == .order ? lang.t("把下面的词块排成这句话的日语", "Arrange the chunks into Japanese")
                                        : lang.t("用日语写出这句话", "Write this in Japanese"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if showFocus {
                    Text(lang.t("重点：", "Focus: ") + sentence.focus).font(.headline).foregroundStyle(Theme.indigo)
                } else if mode != .jaToZh {
                    Button(lang.t("提示：重点搭配/语法", "Hint: key pattern")) { showFocus = true }
                        .buttonStyle(.borderless)
                }
            }
            .frame(maxWidth: .infinity)
            .paperCard(padding: 28)

            Group {
                switch mode {
                case .order: SentenceOrderView(sentence: sentence, onAnswer: answered)
                case .jaToZh: SentenceTranslateView(sentence: sentence, onAnswer: answered)
                case .zhToJa: SentenceWriteView(sentence: sentence, onAnswer: answered)
                }
            }
            .paperCard()
        }
    }

    private func answered(_ ok: Bool, _ answer: String) {
        showFocus = true
        onAnswer(ok, answer)
    }
}

/// Tap chunks into the right order.
struct SentenceOrderView: View {
    let sentence: PracticeSentence
    var onAnswer: (Bool, String) -> Void

    @Environment(\.appLanguage) private var lang
    @State private var pool: [Int] = []      // indices into `shuffled` not yet used
    @State private var picked: [Int] = []
    @State private var shuffled: [String] = []
    @State private var result: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Answer line
            FlowLayout(lineSpacing: 10) {
                ForEach(picked, id: \.self) { i in
                    chunk(shuffled[i], filled: true) {
                        guard result == nil else { return }
                        picked.removeAll { $0 == i }
                        pool.append(i)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
            .padding(12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.rule, style: StrokeStyle(lineWidth: 1, dash: [6, 4])))

            // Remaining chunks
            FlowLayout(lineSpacing: 10) {
                ForEach(pool, id: \.self) { i in
                    chunk(shuffled[i], filled: false) {
                        guard result == nil else { return }
                        pool.removeAll { $0 == i }
                        picked.append(i)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)

            HStack {
                Button(lang.t("重来", "Reset")) {
                    pool = Array(shuffled.indices)
                    picked = []
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(result != nil || picked.isEmpty)
                Spacer()
                Button(lang.t("检查", "Check")) {
                    let built = picked.map { shuffled[$0] }.joined()
                    let ok = PracticeSentence.normalize(built) == PracticeSentence.normalize(sentence.ja)
                    result = ok
                    onAnswer(ok, built)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(result != nil || !pool.isEmpty)
            }

            if let result {
                SentenceAnswerBox(sentence: sentence, ok: result)
            }
        }
        .onAppear {
            guard shuffled.isEmpty else { return }
            var s = sentence.chunks.shuffled()
            if s == sentence.chunks && s.count > 1 { s.swapAt(0, s.count - 1) }
            shuffled = s
            pool = Array(s.indices)
        }
    }

    private func chunk(_ text: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(Theme.mincho(24))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background((filled ? Theme.indigo : Color.secondary).opacity(filled ? 0.16 : 0.1),
                            in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder((filled ? Theme.indigo : Color.secondary).opacity(0.5)))
        }
        .buttonStyle(.plain)
    }
}

/// Japanese → Chinese: write (optional) then compare with the reference and grade yourself.
struct SentenceTranslateView: View {
    let sentence: PracticeSentence
    var onAnswer: (Bool, String) -> Void

    @Environment(\.appLanguage) private var lang
    @State private var typed = ""
    @State private var revealed = false
    @State private var result: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField(lang.t("写下你的翻译（可选）", "Write your translation (optional)"), text: $typed, axis: .vertical)
                .lineLimit(2...4)
                .font(.title3)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.rule))
                .disabled(result != nil)
            if !revealed {
                Button(lang.t("看参考译文", "Show reference")) { revealed = true }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(lang.t("参考译文", "Reference")).font(.caption).foregroundStyle(.secondary)
                    Text(lang.t(sentence.meaning)).font(.title3.weight(.semibold))
                    Text(lang.t("重点：", "Focus: ") + sentence.focus).foregroundStyle(Theme.indigo)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                if result == nil {
                    HStack {
                        Button(lang.t("没翻对", "I missed it")) { grade(false) }.buttonStyle(SecondaryButtonStyle())
                        Button(lang.t("意思翻对了", "I got it")) { grade(true) }.buttonStyle(PrimaryButtonStyle())
                    }
                }
            }
        }
    }

    private func grade(_ ok: Bool) {
        result = ok
        onAnswer(ok, typed.isEmpty ? "（自评）" : typed)
    }
}

/// Chinese → Japanese: handwrite (Vision reads it) or type, then auto-check or self-grade.
struct SentenceWriteView: View {
    let sentence: PracticeSentence
    var onAnswer: (Bool, String) -> Void

    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @State private var keyboard = false
    @State private var typed = ""
    @State private var ink = InkController(penWidth: 4)
    @State private var recognizing = false
    @State private var userText = ""
    @State private var needsSelfGrade = false
    @State private var result: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("", selection: $keyboard) {
                Text(lang.t("手写", "Handwrite")).tag(false)
                Text(lang.t("键盘", "Keyboard")).tag(true)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 300)
            .disabled(result != nil || needsSelfGrade)

            if keyboard {
                TextField(lang.t("输入日语句子", "Type the Japanese sentence"), text: $typed, axis: .vertical)
                    .lineLimit(2...4)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(Theme.mincho(24))
                    .padding(12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.rule))
                    .disabled(result != nil || needsSelfGrade)
            } else {
                AnswerPad(controller: ink, height: 190)
                ToolPalette(controller: ink, tools: [.pen, .eraser])
            }

            if result == nil && !needsSelfGrade {
                HStack {
                    Button(lang.t("不会，看答案", "Show answer")) {
                        userText = "?"
                        finish(false)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    Spacer()
                    Button {
                        Task { await check() }
                    } label: {
                        if recognizing { ProgressView() } else { Text(lang.t("检查", "Check")) }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(keyboard ? typed.isEmpty : ink.strokeCount == 0)
                }
            }

            if needsSelfGrade || result != nil {
                VStack(alignment: .leading, spacing: 8) {
                    if !userText.isEmpty && userText != "?" {
                        Text(lang.t("你的答案：", "Yours: ") + userText).foregroundStyle(.secondary)
                    }
                    if needsSelfGrade {
                        Text(lang.t("和参考答案不完全一样。意思和语法都对的话也算对，请自评：",
                                    "Not an exact match. If the meaning and grammar are right, it counts:"))
                            .font(.subheadline)
                    }
                }
                SentenceAnswerBox(sentence: sentence, ok: result ?? false, neutral: result == nil)
                if needsSelfGrade && result == nil {
                    HStack {
                        Button(lang.t("我写错了", "I got it wrong")) { finish(false) }.buttonStyle(SecondaryButtonStyle())
                        Button(lang.t("我写对了", "I got it right")) { finish(true) }.buttonStyle(PrimaryButtonStyle())
                    }
                }
            }
        }
        .onAppear { ink.pencilOnly = pencilOnly }
    }

    private func check() async {
        if keyboard {
            userText = typed
            if sentence.matches(typed) { finish(true) } else { needsSelfGrade = true }
        } else {
            recognizing = true
            let candidates = await HandwritingRecognizer.recognize(ink.drawing)
            recognizing = false
            userText = candidates.first ?? ""
            if candidates.contains(where: { sentence.matches($0) }) { finish(true) } else { needsSelfGrade = true }
        }
    }

    private func finish(_ ok: Bool) {
        guard result == nil else { return }
        needsSelfGrade = false
        result = ok
        onAnswer(ok, userText.isEmpty ? "✍︎" : userText)
    }
}

struct SentenceAnswerBox: View {
    let sentence: PracticeSentence
    var ok: Bool
    var neutral = false
    @Environment(\.appLanguage) private var lang

    var body: some View {
        let color = neutral ? Theme.indigo : (ok ? Theme.matcha : Theme.vermilion)
        VStack(alignment: .leading, spacing: 6) {
            if !neutral {
                Label(ok ? lang.t("正确！", "Correct!") : lang.t("参考答案：", "Answer:"),
                      systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(color)
            }
            HStack {
                Text(sentence.ja).font(Theme.mincho(24))
                Button { Speaker.shared.speak(sentence.ja) } label: { Image(systemName: "speaker.wave.2.fill") }
                    .buttonStyle(.borderless)
            }
            Text(lang.t(sentence.meaning)).foregroundStyle(.secondary)
            Text(lang.t("重点：", "Focus: ") + sentence.focus).font(.subheadline).foregroundStyle(Theme.indigo)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
}
