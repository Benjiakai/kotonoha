import Foundation

/// Text that exists in both explanation languages.
struct LocalizedText: Codable, Hashable {
    var zh: String
    var en: String
}

struct SubjectManifest: Codable {
    var id: String
    var title: LocalizedText
    var skills: [String]
    var phases: [PhaseInfo]
    var milestones: [MilestoneInfo]
    var packs: [String]
}

struct PhaseInfo: Codable, Identifiable, Hashable {
    var id: String
    var title: LocalizedText
    var months: Int
    var targets: [String: Int]
}

struct MilestoneInfo: Codable, Identifiable, Hashable {
    var id: String
    var title: LocalizedText
    var month: Int
    var level: String
}

/// Reference strokes: each stroke is a list of [x, y] points normalised to 0...1 (KanjiVG geometry).
typealias StrokeSet = [[[Double]]]

struct KanaItem: Codable, Identifiable, Hashable {
    var id: String
    var script: String      // "hiragana" | "katakana"
    var char: String
    var romaji: String
    var row: String
    var order: Int
    var strokes: StrokeSet
}

struct Compound: Codable, Hashable {
    var word: String
    var reading: String
    var meaning: LocalizedText
}

struct KanjiItem: Codable, Identifiable, Hashable {
    var id: String
    var level: String
    var char: String
    var strokeCount: Int
    var onyomi: [String]
    var kunyomi: [String]
    var meaning: LocalizedText
    var zhForm: String
    var compounds: [Compound]
    var note: LocalizedText?
    var order: Int
    var strokes: StrokeSet
}

struct VocabItem: Codable, Identifiable, Hashable {
    var id: String
    var level: String
    var word: String
    var reading: String
    var meaning: LocalizedText
    var pos: String
    var pitch: [Int]?
    var note: LocalizedText?
    var order: Int
}

struct GrammarExample: Codable, Hashable {
    var ja: String
    var zh: String
    var en: String
    /// Phrase chunks for word-order practice (joined they equal `ja`).
    var chunks: [String]?
}

/// A topic group of words (food, transport, exams…).
struct SceneInfo: Codable, Identifiable, Hashable {
    var id: String
    var title: LocalizedText
    var icon: String
    var vocab: [String]
}

/// A practice sentence from the sentence bank.
struct Sentence: Codable, Identifiable, Hashable {
    var id: String
    var scene: String
    var ja: String
    var chunks: [String]
    var meaning: LocalizedText
    var focus: String
}

/// A sentence ready for a drill: from the sentence bank or from a grammar point's examples.
struct PracticeSentence: Identifiable, Hashable {
    var id: String
    /// Content ID that attempts and mistakes are recorded against.
    var contentID: String
    var ja: String
    var chunks: [String]
    var meaning: LocalizedText
    var focus: String
    var tag: String

    init(_ s: Sentence) {
        id = s.id; contentID = s.id; ja = s.ja; chunks = s.chunks; meaning = s.meaning; focus = s.focus; tag = "sentence"
    }

    init(grammar g: GrammarItem, index: Int) {
        let ex = g.examples[index]
        id = "\(g.id)#ex\(index)"; contentID = g.id; ja = ex.ja; chunks = ex.chunks ?? [ex.ja]
        meaning = LocalizedText(zh: ex.zh, en: ex.en); focus = g.pattern; tag = "grammar"
    }

    var canReorder: Bool { chunks.count >= 3 }

    /// Compare answers ignoring spaces and punctuation.
    static func normalize(_ s: String) -> String {
        let drop = Set("。、．，,.！？!?「」『』 　・〜～ー")
        return String(s.filter { !drop.contains($0) })
    }

    func matches(_ answer: String) -> Bool {
        let a = Self.normalize(answer)
        return !a.isEmpty && a == Self.normalize(ja)
    }
}

struct GrammarItem: Codable, Identifiable, Hashable {
    var id: String
    var level: String
    var pattern: String
    var meaning: LocalizedText
    var explanation: LocalizedText
    var examples: [GrammarExample]
    var order: Int
}

struct PassageToken: Codable, Hashable {
    var t: String
    var r: String?
    var g: LocalizedText?
}

struct PassageQuestion: Codable, Identifiable, Hashable {
    var id: String
    var prompt: String
    var options: [String]
    var answer: Int
}

struct Passage: Codable, Identifiable, Hashable {
    var id: String
    var level: String
    var titleJa: String
    var title: LocalizedText
    var tokens: [PassageToken]
    var questions: [PassageQuestion]

    var plainText: String { tokens.map(\.t).joined() }
}

struct Exercise: Codable, Identifiable, Hashable {
    var id: String
    var type: String            // "fillBlank" | "multipleChoice"
    var prompt: String
    var answers: [String]?      // fillBlank: any of these is correct
    var options: [String]?      // multipleChoice
    var answer: Int?            // multipleChoice: index of the correct option
    var tag: String
    var grammarRef: String?
    var explanation: LocalizedText

    var isMultipleChoice: Bool { type == "multipleChoice" }

    var correctAnswerText: String {
        if isMultipleChoice, let options, let answer, options.indices.contains(answer) { return options[answer] }
        return answers?.first ?? ""
    }

    func isCorrect(_ text: String) -> Bool {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
        if isMultipleChoice { return cleaned == correctAnswerText }
        return (answers ?? []).contains(cleaned)
    }
}

/// What kind of study item a content ID points to. Derived from the ID prefix so any subject can reuse it.
enum ItemKind: String, Codable, CaseIterable, Identifiable {
    case kana, kanji, vocab, grammar, exercise, passageQuestion
    var id: String { rawValue }

    init?(contentID: String) {
        let parts = contentID.split(separator: ".")
        guard parts.count >= 2 else { return nil }
        switch parts[1] {
        case "kana": self = .kana
        case "kanji": self = .kanji
        case "vocab": self = .vocab
        case "grammar": self = .grammar
        case "ex": self = .exercise
        case "passage": self = .passageQuestion
        default: return nil
        }
    }

    /// Skills that get a daily "new items" quota.
    static let newItemSkills: [ItemKind] = [.kana, .kanji, .vocab, .grammar]
}
