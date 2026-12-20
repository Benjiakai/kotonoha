import SwiftUI
import SwiftData

struct VocabDetailBlock: View {
    let vocab: VocabItem
    @Environment(\.appLanguage) private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(vocab.word).font(Theme.mincho(40))
                Text(vocab.reading).font(.title2).foregroundStyle(.secondary)
                Button { Speaker.shared.speak(vocab.reading) } label: { Image(systemName: "speaker.wave.2.fill") }
                    .buttonStyle(.borderless)
                Spacer()
                Badge(text: vocab.level, color: Theme.indigo)
                if !vocab.pos.isEmpty { Badge(text: posTitle(vocab.pos), color: Theme.matcha) }
            }
            Text(lang.t(vocab.meaning)).font(.title3.weight(.semibold))
            if let accent = vocab.pitch?.first {
                HStack(spacing: 14) {
                    PitchAccentView(reading: vocab.reading, accent: accent)
                    Text(PitchAccentView.patternName(accent, moraCount: Mora.split(vocab.reading).count, language: lang))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if let note = vocab.note {
                Label(lang.t(note), systemImage: "exclamationmark.bubble")
                    .font(.callout)
                    .padding(10)
                    .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private func posTitle(_ p: String) -> String {
        switch p {
        case "noun": return lang.t("名词", "noun")
        case "verb1": return lang.t("五段动词", "godan verb")
        case "verb2": return lang.t("一段动词", "ichidan verb")
        case "verb3": return lang.t("不规则动词", "irregular verb")
        case "adj-i": return lang.t("い形容词", "i-adjective")
        case "adj-na": return lang.t("な形容词", "na-adjective")
        case "adv": return lang.t("副词", "adverb")
        case "pron": return lang.t("代词", "pronoun")
        case "expr": return lang.t("寒暄语", "expression")
        case "interj": return lang.t("感叹词", "interjection")
        default: return p
        }
    }
}

struct GrammarDetailBlock: View {
    let grammar: GrammarItem
    @Environment(\.appLanguage) private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(grammar.pattern).font(Theme.minchoBold(30))
                Spacer()
                Badge(text: grammar.level, color: Theme.gold)
            }
            Text(lang.t(grammar.meaning)).font(.title3.weight(.semibold))
            Text(lang.t(grammar.explanation)).fixedSize(horizontal: false, vertical: true)
            Divider()
            ForEach(grammar.examples, id: \.ja) { ex in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(ex.ja).font(Theme.mincho(22))
                        Button { Speaker.shared.speak(ex.ja) } label: { Image(systemName: "speaker.wave.2") }
                            .buttonStyle(.borderless)
                    }
                    Text(lang == .zh ? ex.zh : ex.en).foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// 词汇与语法 tab.
struct VocabGrammarView: View {
    enum Pane: String, CaseIterable, Identifiable { case vocab, scenes, grammar, practice; var id: String { rawValue } }
    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang
    @State private var section: Pane = .vocab
    @State private var search = ""
    @State private var level = "N5"
    @State private var selectedVocab: VocabItem?
    @State private var exerciseSet: ExerciseSet?

    struct ExerciseSet: Identifiable { let id = UUID(); let title: String; let items: [Exercise] }

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $section) {
                Text(lang.t("词汇", "Vocabulary")).tag(Pane.vocab)
                Text(lang.t("场景", "Scenes")).tag(Pane.scenes)
                Text(lang.t("语法", "Grammar")).tag(Pane.grammar)
                Text(lang.t("练习", "Practice")).tag(Pane.practice)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 520)
            .padding()

            if section == .vocab {
                Picker("", selection: $level) {
                    ForEach(["N5", "N4", "N3", "N2", "N1"], id: \.self) { l in
                        Text("\(l) · \(store.vocab(level: l).count)").tag(l)
                    }
                    Text(lang.t("全部", "All")).tag("all")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 620)
                .padding(.horizontal)
                .padding(.bottom, 8)
                vocabList
            } else if section == .scenes {
                SceneGridView()
            } else if section == .grammar {
                grammarList
            } else {
                PracticeHubView()
            }
        }
        .navigationDestination(for: SceneInfo.self) { s in
            SceneDetailView(scene: s)
        }
        .navigationDestination(for: GrammarItem.self) { g in
            GrammarLessonView(grammar: g)
        }
        .paperBackground()
        .navigationTitle(lang.t("词汇与语法", "Vocab & Grammar"))
        .searchable(text: $search)
        .sheet(item: $selectedVocab) { v in
            VocabPracticeSheet(vocab: v)
        }
        .fullScreenCover(item: $exerciseSet) { set in
            ExerciseSessionView(title: set.title, exercises: set.items)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    exerciseSet = ExerciseSet(title: lang.t("语法综合练习", "Mixed grammar practice"), items: Array(store.exercises.shuffled().prefix(12)))
                } label: { Label(lang.t("综合练习", "Mixed practice"), systemImage: "pencil.and.list.clipboard") }
            }
        }
    }

    private var filteredVocab: [VocabItem] {
        let base = level == "all" ? store.vocab : store.vocab(level: level)
        guard !search.isEmpty else { return base }
        return base.filter { $0.word.contains(search) || $0.reading.contains(search) || $0.meaning.zh.contains(search) || $0.meaning.en.localizedCaseInsensitiveContains(search) }
    }

    private var vocabList: some View {
        List(filteredVocab) { v in
            Button { selectedVocab = v } label: {
                HStack(spacing: 16) {
                    Text(v.word).font(Theme.mincho(24)).frame(minWidth: 110, alignment: .leading)
                    Text(v.reading).foregroundStyle(.secondary).frame(minWidth: 120, alignment: .leading)
                    if let a = v.pitch?.first { Text("[\(a)]").font(.caption.monospacedDigit()).foregroundStyle(Theme.vermilion) }
                    Spacer()
                    Text(lang.t(v.meaning)).lineLimit(1)
                    Button { Speaker.shared.speak(v.reading) } label: { Image(systemName: "speaker.wave.2") }
                        .buttonStyle(.borderless)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
    }

    private var grammarList: some View {
        let matches = store.grammar.filter {
            search.isEmpty || $0.pattern.contains(search) || $0.meaning.zh.contains(search)
                || $0.meaning.en.localizedCaseInsensitiveContains(search)
        }
        return List {
            ForEach(ContentStore.levels.filter { l in matches.contains { $0.level == l } }, id: \.self) { level in
                Section("JLPT \(level) · \(matches.filter { $0.level == level }.count)") {
                    ForEach(matches.filter { $0.level == level }) { g in
                        NavigationLink(value: g) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(g.pattern).font(Theme.mincho(22))
                                Text(lang.t(g.meaning)).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .listRowBackground(Theme.card)
            }
        }
        .scrollContentBackground(.hidden)
    }
}

struct GrammarLessonView: View {
    let grammar: GrammarItem
    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang
    @State private var practicing = false
    @State private var sentenceRequest: SentenceDrillRequest?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                GrammarDetailBlock(grammar: grammar).paperCard(padding: 28)
                let related = store.exercises(forGrammar: grammar.id)
                if !related.isEmpty {
                    Button(lang.t("练习这个语法（\(related.count) 题）", "Practice this (\(related.count) questions)")) { practicing = true }
                        .buttonStyle(PrimaryButtonStyle())
                }
                let sentences = grammar.examples.indices.map { PracticeSentence(grammar: grammar, index: $0) }
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: lang.t("例句练习", "Sentence practice"))
                    HStack(spacing: 12) {
                        ForEach(SentenceDrillMode.allCases) { m in
                            let pool = m == .order ? sentences.filter(\.canReorder) : sentences
                            Button(m.title(lang)) {
                                sentenceRequest = SentenceDrillRequest(mode: m, title: "\(m.title(lang)) · \(grammar.pattern)", items: pool.shuffled())
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            .disabled(pool.isEmpty)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .paperCard()
            }
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .paperBackground()
        .navigationTitle(grammar.pattern)
        .fullScreenCover(isPresented: $practicing) {
            ExerciseSessionView(title: grammar.pattern, exercises: store.exercises(forGrammar: grammar.id))
        }
        .fullScreenCover(item: $sentenceRequest) { r in SentenceDrillSession(request: r) }
    }
}


/// Word detail plus Apple Pencil writing practice for the whole word.
struct VocabPracticeSheet: View {
    let vocab: VocabItem
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @State private var ink = WordInk()
    @State private var mode: WritingMode = .trace
    @State private var reveal = false
    @State private var inReviews = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VocabDetailBlock(vocab: vocab).paperCard()
                    VStack(spacing: 14) {
                        HStack {
                            SectionTitle(text: lang.t("书写练习", "Writing practice"))
                            Picker("", selection: $mode) {
                                ForEach(WritingMode.allCases) { m in Text(m.title(lang)).tag(m) }
                            }
                            .pickerStyle(.segmented)
                            .frame(maxWidth: 300)
                        }
                        if mode == .copy {
                            Text(vocab.word).font(Theme.mincho(48))
                        }
                        WordWritingView(ink: ink, showModel: mode == .trace, reveal: reveal, maxCell: 180)
                        if let msg = ink.message(lang) {
                            Label(msg, systemImage: ink.allCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(ink.allCorrect ? Theme.matcha : Theme.vermilion)
                                .font(.headline)
                        }
                        HStack {
                            WordToolBar(ink: ink)
                            Spacer()
                            Button(lang.t("看答案", "Show")) { reveal.toggle() }.buttonStyle(SecondaryButtonStyle())
                            Button(lang.t("检查", "Check")) {
                                let ok = ink.check()
                                StudyService.logPractice(ctx, contentID: vocab.id, correct: ok)
                            }
                            .buttonStyle(PrimaryButtonStyle())
                            .disabled(!ink.hasInk)
                        }
                    }
                    .paperCard()
                }
                .padding(24)
            }
            .paperBackground()
            .navigationTitle(vocab.word)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(lang.t("关闭", "Close")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(inReviews ? lang.t("已在复习中", "In reviews") : lang.t("加入复习", "Add to reviews")) {
                        StudyService.introduce(ctx, contentIDs: [vocab.id], kind: .vocab)
                        inReviews = true
                    }
                    .disabled(inReviews)
                }
            }
            .onAppear {
                ink.configure(word: vocab.word, store: store, pencilOnly: pencilOnly)
                inReviews = StudyService.introducedIDs(ctx, kind: .vocab).contains(vocab.id)
            }
            .onChange(of: mode) { _, _ in ink.clear(); reveal = false }
        }
        .presentationDetents([.large])
    }
}
