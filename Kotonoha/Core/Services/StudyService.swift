import Foundation
import SwiftData

/// All writes to study progress go through here, so every module (review, reading, exercises)
/// updates SRS cards, stats and the mistake notebook the same way.
@MainActor
enum StudyService {

    // MARK: Profile & stats

    static func profile(_ ctx: ModelContext) -> LearnerProfile {
        if let p = try? ctx.fetch(FetchDescriptor<LearnerProfile>()).first { return p }
        let p = LearnerProfile(startDate: Calendar.current.startOfDay(for: .now), examDate: LearnerProfile.defaultExamDate())
        ctx.insert(p)
        try? ctx.save()
        return p
    }

    static func stat(_ ctx: ModelContext, for date: Date = .now) -> DailyStat {
        let key = DailyStat.dayKey(date)
        var d = FetchDescriptor<DailyStat>(predicate: #Predicate<DailyStat> { $0.day == key })
        d.fetchLimit = 1
        if let s = try? ctx.fetch(d).first { return s }
        let s = DailyStat(date: date)
        ctx.insert(s)
        return s
    }

    static func addStudyTime(_ ctx: ModelContext, seconds: Int) {
        guard seconds > 0 else { return }
        stat(ctx).seconds += min(seconds, 3 * 3600)
        try? ctx.save()
    }

    static func streak(_ ctx: ModelContext) -> Int {
        let stats = (try? ctx.fetch(FetchDescriptor<DailyStat>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []
        let active = Set(stats.filter { $0.reviews + $0.exercises + $0.totalNew > 0 }.map(\.day))
        let cal = Calendar.current
        var day = cal.startOfDay(for: .now)
        if !active.contains(DailyStat.dayKey(day)) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while active.contains(DailyStat.dayKey(day)) {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    // MARK: Cards

    static func cardTypes(for kind: ItemKind) -> [CardType] {
        switch kind {
        case .kana, .kanji: return [.recognition, .writing]
        case .vocab: return vocabWritingEnabled ? [.recognition, .recall, .writing] : [.recognition, .recall]
        case .grammar: return [.recognition]
        case .exercise, .passageQuestion: return [.mistake]
        }
    }

    static var vocabWritingEnabled: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.vocabWritingCards) as? Bool ?? true
    }

    /// Adds word-writing cards for vocabulary learned before writing cards existed.
    static func ensureVocabWritingCards(_ ctx: ModelContext) {
        guard vocabWritingEnabled else { return }
        let k = ItemKind.vocab.rawValue
        let writing = CardType.writing.rawValue
        let all = (try? ctx.fetch(FetchDescriptor<ReviewCard>(predicate: #Predicate<ReviewCard> { $0.kindRaw == k }))) ?? []
        let have = Set(all.filter { $0.cardTypeRaw == writing }.map(\.contentID))
        let need = Set(all.map(\.contentID)).subtracting(have)
        guard !need.isEmpty else { return }
        for id in need { ctx.insert(ReviewCard(contentID: id, kind: .vocab, cardType: .writing, due: .now)) }
        try? ctx.save()
    }

    static func introducedIDs(_ ctx: ModelContext, kind: ItemKind) -> Set<String> {
        let k = kind.rawValue
        let mistake = CardType.mistake.rawValue
        let d = FetchDescriptor<ReviewCard>(predicate: #Predicate<ReviewCard> { $0.kindRaw == k && $0.cardTypeRaw != mistake })
        let cards = (try? ctx.fetch(d)) ?? []
        return Set(cards.map(\.contentID))
    }

    static func card(_ ctx: ModelContext, key: String) -> ReviewCard? {
        var d = FetchDescriptor<ReviewCard>(predicate: #Predicate<ReviewCard> { $0.key == key })
        d.fetchLimit = 1
        return try? ctx.fetch(d).first
    }

    /// Marks items as learned: creates their review cards and counts them toward today's quota.
    static func introduce(_ ctx: ModelContext, contentIDs: [String], kind: ItemKind) {
        var added = 0
        for id in contentIDs {
            var isNew = false
            for type in cardTypes(for: kind) {
                let key = ReviewCard.makeKey(contentID: id, cardType: type)
                if card(ctx, key: key) == nil {
                    // Writing cards come one minute later so recognition is asked first.
                    let due = Date.now.addingTimeInterval(type == .writing || type == .recall ? 60 : 0)
                    ctx.insert(ReviewCard(contentID: id, kind: kind, cardType: type, due: due))
                    isNew = true
                }
            }
            if isNew { added += 1 }
        }
        if added > 0 { stat(ctx).addNew(kind, added) }
        try? ctx.save()
    }

    static func dueCards(_ ctx: ModelContext, now: Date = .now, limit: Int = 300) -> [ReviewCard] {
        var d = FetchDescriptor<ReviewCard>(predicate: #Predicate<ReviewCard> { $0.due <= now && $0.suspended == false },
                                            sortBy: [SortDescriptor(\.due)])
        d.fetchLimit = limit
        let cards = (try? ctx.fetch(d)) ?? []
        // Interleave kinds so similar cards don't come back to back.
        var buckets: [String: [ReviewCard]] = [:]
        var orderKeys: [String] = []
        for c in cards {
            if buckets[c.kindRaw] == nil { orderKeys.append(c.kindRaw) }
            buckets[c.kindRaw, default: []].append(c)
        }
        var result: [ReviewCard] = []
        var i = 0
        while result.count < cards.count {
            for k in orderKeys {
                if let list = buckets[k], i < list.count { result.append(list[i]) }
            }
            i += 1
        }
        return result
    }

    static func dueCount(_ ctx: ModelContext, now: Date = .now) -> Int {
        let d = FetchDescriptor<ReviewCard>(predicate: #Predicate<ReviewCard> { $0.due <= now && $0.suspended == false })
        return (try? ctx.fetchCount(d)) ?? 0
    }

    static func scheduler(_ ctx: ModelContext) -> FSRSScheduler {
        var s = FSRSScheduler()
        s.requestRetention = profile(ctx).targetRetention
        return s
    }

    static func answer(_ ctx: ModelContext, card: ReviewCard, rating: Rating, input: InputMode, now: Date = .now) {
        let s = scheduler(ctx)
        let elapsed = card.lastReview.map { now.timeIntervalSince($0) / 86_400 } ?? 0
        let r = s.schedule(state: card.state, stability: card.stability, difficulty: card.difficulty,
                           lastReview: card.lastReview, now: now, rating: rating)
        if card.state == .review && rating == .again { card.lapses += 1 }
        card.state = r.state
        card.stability = r.stability
        card.difficulty = r.difficulty
        card.due = r.due
        card.lastReview = now
        card.reps += 1
        let log = ReviewLog(date: now, rating: rating.rawValue, elapsedDays: elapsed, scheduledDays: r.scheduledDays, inputMode: input)
        ctx.insert(log)
        log.card = card

        let st = stat(ctx)
        st.reviews += 1
        if rating != .again { st.correctReviews += 1 }

        if card.cardType == .mistake, let entry = mistake(ctx, contentID: card.contentID) {
            if rating == .again {
                entry.streakRight = 0
                entry.timesWrong += 1
            } else {
                entry.streakRight += 1
                if entry.streakRight >= 3 {
                    entry.mastered = true
                    card.suspended = true
                }
            }
            entry.updatedAt = now
        }
        try? ctx.save()
    }

    // MARK: Attempts & mistake notebook

    static func mistake(_ ctx: ModelContext, contentID: String) -> MistakeEntry? {
        var d = FetchDescriptor<MistakeEntry>(predicate: #Predicate<MistakeEntry> { $0.contentID == contentID })
        d.fetchLimit = 1
        return try? ctx.fetch(d).first
    }

    /// Records any graded answer. Wrong answers go to the 错题本 and get a review card due tomorrow.
    static func recordAttempt(_ ctx: ModelContext, contentID: String, source: String, correct: Bool,
                              userAnswer: String, correctAnswer: String, tag: String, prompt: String) {
        ctx.insert(Attempt(contentID: contentID, source: source, correct: correct,
                           userAnswer: userAnswer, correctAnswer: correctAnswer, tag: tag))
        stat(ctx).exercises += 1

        if !correct {
            if let entry = mistake(ctx, contentID: contentID) {
                entry.timesWrong += 1
                entry.streakRight = 0
                entry.mastered = false
                entry.lastWrongAnswer = userAnswer
                entry.updatedAt = .now
            } else {
                ctx.insert(MistakeEntry(contentID: contentID, tag: tag, prompt: prompt,
                                        correctAnswer: correctAnswer, wrongAnswer: userAnswer))
            }
            let kind = ItemKind(contentID: contentID) ?? .exercise
            let key = ReviewCard.makeKey(contentID: contentID, cardType: .mistake)
            let tomorrow = FSRSScheduler.dueDate(daysFrom: .now, days: 1)
            if let c = card(ctx, key: key) {
                c.suspended = false
                c.state = .new
                c.due = min(c.due, tomorrow)
            } else {
                ctx.insert(ReviewCard(contentID: contentID, kind: kind, cardType: .mistake, due: tomorrow))
            }
        }
        try? ctx.save()
    }

    // MARK: Ink

    static func ink(_ ctx: ModelContext, contentID: String, surface: InkSurface) -> InkDocument? {
        let key = InkDocument.makeKey(contentID: contentID, surface: surface)
        var d = FetchDescriptor<InkDocument>(predicate: #Predicate<InkDocument> { $0.key == key })
        d.fetchLimit = 1
        return try? ctx.fetch(d).first
    }

    static func saveInk(_ ctx: ModelContext, contentID: String, surface: InkSurface, data: Data) {
        if let doc = ink(ctx, contentID: contentID, surface: surface) {
            doc.drawingData = data
            doc.updatedAt = .now
        } else {
            ctx.insert(InkDocument(contentID: contentID, surface: surface, drawingData: data))
        }
        try? ctx.save()
    }

    // MARK: Reset

    static func resetAllProgress(_ ctx: ModelContext) {
        try? ctx.delete(model: ReviewLog.self)
        try? ctx.delete(model: ReviewCard.self)
        try? ctx.delete(model: Attempt.self)
        try? ctx.delete(model: MistakeEntry.self)
        try? ctx.delete(model: InkDocument.self)
        try? ctx.delete(model: DailyStat.self)
        try? ctx.save()
    }
}

extension StudyService {
    /// Writing practice outside reviews: logged for analytics, never added to the mistake notebook.
    static func logPractice(_ ctx: ModelContext, contentID: String, correct: Bool) {
        ctx.insert(Attempt(contentID: contentID, source: "practice", correct: correct,
                           userAnswer: "", correctAnswer: "", tag: "writing"))
        try? ctx.save()
    }
}
