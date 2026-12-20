import Foundation
import Observation

enum ContentError: Error, CustomStringConvertible {
    case missing(String)
    var description: String {
        switch self { case .missing(let n): return "Missing content file \(n).json" }
    }
}

/// Read-only curriculum loaded from the bundled JSON content packs.
@MainActor
@Observable
final class ContentStore {
    private(set) var subject: SubjectManifest?
    private(set) var kana: [KanaItem] = []
    private(set) var kanji: [KanjiItem] = []
    private(set) var vocab: [VocabItem] = []
    private(set) var grammar: [GrammarItem] = []
    private(set) var passages: [Passage] = []
    private(set) var exercises: [Exercise] = []
    private(set) var scenes: [SceneInfo] = []
    private(set) var sentences: [Sentence] = []
    private(set) var loadError: String?

    @ObservationIgnored private var kanaByID: [String: KanaItem] = [:]
    @ObservationIgnored private var kanjiByID: [String: KanjiItem] = [:]
    @ObservationIgnored private var kanjiByChar: [String: KanjiItem] = [:]
    @ObservationIgnored private var vocabByID: [String: VocabItem] = [:]
    @ObservationIgnored private var vocabByWord: [String: VocabItem] = [:]
    @ObservationIgnored private var grammarByID: [String: GrammarItem] = [:]
    @ObservationIgnored private var exerciseByID: [String: Exercise] = [:]
    @ObservationIgnored private var sentenceByID: [String: Sentence] = [:]
    @ObservationIgnored private var strokeTable: [String: StrokeSet]?
    @ObservationIgnored private var bundle: Bundle = .main
    @ObservationIgnored private var questionByID: [String: (Passage, PassageQuestion)] = [:]

    init(bundle: Bundle = .main) {
        load(bundle: bundle)
    }

    func load(bundle: Bundle) {
        self.bundle = bundle
        strokeTable = nil
        do {
            subject = try decode("ja-subject", bundle)
            kana = try decode("ja-p1-kana", bundle)
            kanji = try decode("ja-p1-kanji", bundle)
            vocab = try decode("ja-vocab", bundle)
            grammar = try decode("ja-p1-grammar", bundle)
            passages = try decode("ja-p1-passages", bundle)
            exercises = try decode("ja-p1-exercises", bundle)
            let sceneList: [SceneInfo]? = try? decode("ja-scenes", bundle)
            scenes = sceneList ?? []
            let sentenceList: [Sentence]? = try? decode("ja-sentences", bundle)
            sentences = sentenceList ?? []
            loadError = nil
        } catch {
            loadError = String(describing: error)
        }
        kanaByID = Dictionary(kana.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        kanjiByID = Dictionary(kanji.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        kanjiByChar = Dictionary(kanji.map { ($0.char, $0) }, uniquingKeysWith: { a, _ in a })
        vocabByID = Dictionary(vocab.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        vocabByWord = Dictionary(vocab.map { ($0.word, $0) }, uniquingKeysWith: { a, _ in a })
        grammarByID = Dictionary(grammar.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        exerciseByID = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        sentenceByID = Dictionary(sentences.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var q: [String: (Passage, PassageQuestion)] = [:]
        for p in passages { for question in p.questions { q[question.id] = (p, question) } }
        questionByID = q
    }

    private func decode<T: Decodable>(_ name: String, _ bundle: Bundle) throws -> T {
        guard let url = bundle.url(forResource: name, withExtension: "json") else { throw ContentError.missing(name) }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(T.self, from: data)
    }

    /// Stroke data for any character used in the vocabulary (loaded on first use, ~2,100 characters).
    func strokes(for char: String) -> StrokeSet? {
        if strokeTable == nil {
            strokeTable = (try? decode("ja-strokes", bundle)) ?? [:]
        }
        return strokeTable?[char]
    }

    func vocab(level: String) -> [VocabItem] { vocab.filter { $0.level == level } }
    func grammar(level: String) -> [GrammarItem] { grammar.filter { $0.level == level } }

    static let levels = ["N5", "N4", "N3", "N2", "N1"]
    static func levelRank(_ level: String) -> Int { levels.firstIndex(of: level) ?? levels.count }

    func scene(_ id: String) -> SceneInfo? { scenes.first { $0.id == id } }
    func vocab(scene id: String) -> [VocabItem] { (scene(id)?.vocab ?? []).compactMap { vocabByID[$0] } }
    func sentence(_ id: String) -> Sentence? { sentenceByID[id] }
    func sentences(scene id: String) -> [Sentence] { sentences.filter { $0.scene == id } }

    /// Example sentences of every grammar point at a level ("all" for every level).
    func grammarSentences(level: String) -> [PracticeSentence] {
        grammar.filter { level == "all" || $0.level == level }
            .flatMap { g in g.examples.indices.map { PracticeSentence(grammar: g, index: $0) } }
    }

    // MARK: Lookups
    func kanaItem(_ id: String) -> KanaItem? { kanaByID[id] }
    func kanjiItem(_ id: String) -> KanjiItem? { kanjiByID[id] }
    func kanjiItem(char: String) -> KanjiItem? { kanjiByChar[char] }
    func vocabItem(_ id: String) -> VocabItem? { vocabByID[id] }
    func vocabItem(word: String) -> VocabItem? { vocabByWord[word] }
    func grammarItem(_ id: String) -> GrammarItem? { grammarByID[id] }
    func exercise(_ id: String) -> Exercise? { exerciseByID[id] }
    func passageQuestion(_ id: String) -> (Passage, PassageQuestion)? { questionByID[id] }

    /// All content IDs of a kind, in curriculum order.
    func orderedIDs(_ kind: ItemKind) -> [String] {
        switch kind {
        case .kana: return kana.sorted { $0.order < $1.order }.map(\.id)
        case .kanji: return kanji.sorted { $0.order < $1.order }.map(\.id)
        case .vocab:
            return vocab.sorted {
                let a = Self.levelRank($0.level), b = Self.levelRank($1.level)
                return a != b ? a < b : $0.order < $1.order
            }.map(\.id)
        case .grammar:
            return grammar.sorted {
                let a = Self.levelRank($0.level), b = Self.levelRank($1.level)
                return a != b ? a < b : $0.order < $1.order
            }.map(\.id)
        case .exercise: return exercises.map(\.id)
        case .passageQuestion: return passages.flatMap { $0.questions.map(\.id) }
        }
    }

    func exercises(forGrammar id: String) -> [Exercise] { exercises.filter { $0.grammarRef == id } }

    /// Short label for any content ID (used in lists like the mistake notebook).
    func label(for contentID: String) -> String {
        guard let kind = ItemKind(contentID: contentID) else { return sentence(contentID)?.ja ?? contentID }
        switch kind {
        case .kana: return kanaItem(contentID)?.char ?? contentID
        case .kanji: return kanjiItem(contentID)?.char ?? contentID
        case .vocab: return vocabItem(contentID)?.word ?? contentID
        case .grammar: return grammarItem(contentID)?.pattern ?? contentID
        case .exercise: return exercise(contentID)?.prompt ?? sentence(contentID)?.ja ?? contentID
        case .passageQuestion: return passageQuestion(contentID)?.1.prompt ?? contentID
        }
    }
}
