import Foundation
import SwiftData

enum CardType: String, Codable, CaseIterable {
    case recognition    // see the item, recall meaning/reading
    case recall         // see the meaning, produce the word
    case writing        // write the character with Apple Pencil
    case mistake        // re-ask a question you got wrong
}

enum CardState: String, Codable {
    case new, learning, review, relearning
}

enum InputMode: String, Codable {
    case tapped, typed, handwritten, selfGraded
}

enum InkSurface: String, Codable {
    case practice, scratchpad, annotation, genkouyoushi
}

/// Your settings for the study plan. One per device.
@Model
final class LearnerProfile {
    var startDate: Date
    var examDate: Date
    var weekdayMinutes: Int
    var weekendMinutes: Int
    var targetRetention: Double
    var createdAt: Date
    // Added in v3.3. Defaults keep older databases readable (lightweight migration).
    /// Which exam the plan aims at (ExamPreset raw value); empty until the user sets up the plan.
    var examKindRaw: String = ""
    /// Name shown on Today, e.g. "EJU 2028 第1回" or the user's own label.
    var examName: String = ""
    /// Study minutes for each weekday, Sunday first ("0,150,150,150,150,150,180"). 0 = rest day.
    /// Empty means "use weekdayMinutes / weekendMinutes".
    var dailyMinutesCSV: String = ""

    init(startDate: Date, examDate: Date, weekdayMinutes: Int = 150, weekendMinutes: Int = 180, targetRetention: Double = 0.9) {
        self.startDate = startDate
        self.examDate = examDate
        self.weekdayMinutes = weekdayMinutes
        self.weekendMinutes = weekendMinutes
        self.targetRetention = targetRetention
        self.createdAt = .now
    }

    static func defaultExamDate() -> Date {
        // EJU first session is usually the third Sunday of June. 18 June 2028 is our default.
        var c = DateComponents()
        c.year = 2028; c.month = 6; c.day = 18; c.hour = 9
        return Calendar.current.date(from: c) ?? Date.now.addingTimeInterval(548 * 86_400)
    }
}

extension LearnerProfile {
    /// Minutes per weekday, index 0 = Sunday … 6 = Saturday (Calendar weekday − 1).
    var dailyMinutes: [Int] {
        get {
            let parts = dailyMinutesCSV.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parts.count == 7 { return parts }
            return (0..<7).map { ($0 == 0 || $0 == 6) ? weekendMinutes : weekdayMinutes }
        }
        set {
            var v = Array(newValue.prefix(7))
            while v.count < 7 { v.append(0) }
            dailyMinutesCSV = v.map { String(max(0, $0)) }.joined(separator: ",")
            // Keep the older fields roughly in step for anything that still reads them.
            let weekdays = v[1...5].filter { $0 > 0 }
            let weekends = [v[0], v[6]].filter { $0 > 0 }
            weekdayMinutes = weekdays.isEmpty ? 0 : weekdays.reduce(0, +) / weekdays.count
            weekendMinutes = weekends.isEmpty ? 0 : weekends.reduce(0, +) / weekends.count
        }
    }

    func minutes(on date: Date) -> Int {
        let i = Calendar.current.component(.weekday, from: date) - 1
        let m = dailyMinutes
        return m.indices.contains(i) ? m[i] : 0
    }

    var weeklyMinutes: Int { dailyMinutes.reduce(0, +) }
}

/// Spaced-repetition state for one card (an item plus a way of asking it).
@Model
final class ReviewCard {
    #Index<ReviewCard>([\.due], [\.contentID])

    @Attribute(.unique) var key: String
    var subjectID: String
    var contentID: String
    var kindRaw: String
    var cardTypeRaw: String
    var stateRaw: String
    var stability: Double
    var difficulty: Double
    var due: Date
    var lastReview: Date?
    var reps: Int
    var lapses: Int
    var suspended: Bool
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \ReviewLog.card) var logs: [ReviewLog] = []

    init(subjectID: String = "ja", contentID: String, kind: ItemKind, cardType: CardType, due: Date = .now) {
        self.key = ReviewCard.makeKey(contentID: contentID, cardType: cardType)
        self.subjectID = subjectID
        self.contentID = contentID
        self.kindRaw = kind.rawValue
        self.cardTypeRaw = cardType.rawValue
        self.stateRaw = CardState.new.rawValue
        self.stability = 0
        self.difficulty = 0
        self.due = due
        self.lastReview = nil
        self.reps = 0
        self.lapses = 0
        self.suspended = false
        self.createdAt = .now
    }

    static func makeKey(contentID: String, cardType: CardType) -> String { "\(contentID)#\(cardType.rawValue)" }

    var kind: ItemKind { ItemKind(rawValue: kindRaw) ?? .vocab }
    var cardType: CardType { CardType(rawValue: cardTypeRaw) ?? .recognition }
    var state: CardState {
        get { CardState(rawValue: stateRaw) ?? .new }
        set { stateRaw = newValue.rawValue }
    }
}

@Model
final class ReviewLog {
    var date: Date
    var rating: Int
    var elapsedDays: Double
    var scheduledDays: Double
    var inputModeRaw: String
    var card: ReviewCard?

    init(date: Date = .now, rating: Int, elapsedDays: Double, scheduledDays: Double, inputMode: InputMode) {
        self.date = date
        self.rating = rating
        self.elapsedDays = elapsedDays
        self.scheduledDays = scheduledDays
        self.inputModeRaw = inputMode.rawValue
    }
}

/// Every graded answer in any module.
@Model
final class Attempt {
    var date: Date
    var contentID: String
    var source: String
    var correct: Bool
    var userAnswer: String
    var correctAnswer: String
    var tag: String

    init(contentID: String, source: String, correct: Bool, userAnswer: String, correctAnswer: String, tag: String) {
        self.date = .now
        self.contentID = contentID
        self.source = source
        self.correct = correct
        self.userAnswer = userAnswer
        self.correctAnswer = correctAnswer
        self.tag = tag
    }
}

/// 错题本 entry.
@Model
final class MistakeEntry {
    @Attribute(.unique) var contentID: String
    var tag: String
    var prompt: String
    var correctAnswer: String
    var lastWrongAnswer: String
    var timesWrong: Int
    var streakRight: Int
    var mastered: Bool
    var note: String
    var createdAt: Date
    var updatedAt: Date

    init(contentID: String, tag: String, prompt: String, correctAnswer: String, wrongAnswer: String) {
        self.contentID = contentID
        self.tag = tag
        self.prompt = prompt
        self.correctAnswer = correctAnswer
        self.lastWrongAnswer = wrongAnswer
        self.timesWrong = 1
        self.streakRight = 0
        self.mastered = false
        self.note = ""
        self.createdAt = .now
        self.updatedAt = .now
    }
}

/// Apple Pencil ink saved for a passage, question or practice sheet.
@Model
final class InkDocument {
    @Attribute(.unique) var key: String
    var contentID: String
    var surfaceRaw: String
    @Attribute(.externalStorage) var drawingData: Data
    var updatedAt: Date

    init(contentID: String, surface: InkSurface, drawingData: Data) {
        self.key = InkDocument.makeKey(contentID: contentID, surface: surface)
        self.contentID = contentID
        self.surfaceRaw = surface.rawValue
        self.drawingData = drawingData
        self.updatedAt = .now
    }

    static func makeKey(contentID: String, surface: InkSurface) -> String { "\(contentID)#\(surface.rawValue)" }
}

/// Totals per calendar day, for streaks and charts.
@Model
final class DailyStat {
    @Attribute(.unique) var day: String
    var date: Date
    var reviews: Int
    var correctReviews: Int
    var exercises: Int
    var seconds: Int
    var newKana: Int
    var newKanji: Int
    var newVocab: Int
    var newGrammar: Int

    init(date: Date) {
        self.day = DailyStat.dayKey(date)
        self.date = Calendar.current.startOfDay(for: date)
        self.reviews = 0
        self.correctReviews = 0
        self.exercises = 0
        self.seconds = 0
        self.newKana = 0
        self.newKanji = 0
        self.newVocab = 0
        self.newGrammar = 0
    }

    static func dayKey(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func newCount(_ kind: ItemKind) -> Int {
        switch kind {
        case .kana: return newKana
        case .kanji: return newKanji
        case .vocab: return newVocab
        case .grammar: return newGrammar
        default: return 0
        }
    }

    func addNew(_ kind: ItemKind, _ n: Int = 1) {
        switch kind {
        case .kana: newKana += n
        case .kanji: newKanji += n
        case .vocab: newVocab += n
        case .grammar: newGrammar += n
        default: break
        }
    }

    var totalNew: Int { newKana + newKanji + newVocab + newGrammar }
}

enum AppSchema {
    static let models: [any PersistentModel.Type] = [
        LearnerProfile.self, ReviewCard.self, ReviewLog.self, Attempt.self,
        MistakeEntry.self, InkDocument.self, DailyStat.self
    ]
}
