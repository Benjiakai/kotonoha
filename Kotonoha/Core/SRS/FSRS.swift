import Foundation

enum Rating: Int, CaseIterable, Identifiable {
    case again = 1, hard, good, easy
    var id: Int { rawValue }
}

struct SchedulingResult {
    var state: CardState
    var stability: Double
    var difficulty: Double
    var due: Date
    var scheduledDays: Double
}

/// Any spaced-repetition algorithm. FSRS is the default; SM-2 could be swapped in.
protocol Scheduler {
    func schedule(state: CardState, stability: Double, difficulty: Double,
                  lastReview: Date?, now: Date, rating: Rating) -> SchedulingResult
}

/// FSRS-5 with the published default weights.
struct FSRSScheduler: Scheduler {
    static let defaultWeights: [Double] = [
        0.40255, 1.18385, 3.173, 15.69105, 7.1949, 0.5345, 1.4604, 0.0046, 1.54575, 0.1192,
        1.01925, 1.9395, 0.11, 0.29605, 2.2698, 0.2315, 2.9898, 0.51655, 0.6621
    ]

    var w: [Double] = FSRSScheduler.defaultWeights
    var requestRetention: Double = 0.9
    var maximumInterval: Double = 365

    private let decay = -0.5
    private var factor: Double { pow(0.9, 1 / decay) - 1 }   // 19/81

    func retrievability(elapsedDays t: Double, stability s: Double) -> Double {
        guard s > 0 else { return 0 }
        return pow(1 + factor * t / s, decay)
    }

    func nextInterval(_ s: Double) -> Double {
        let raw = s / factor * (pow(requestRetention, 1 / decay) - 1)
        return min(max(raw.rounded(), 1), maximumInterval)
    }

    private func clampD(_ d: Double) -> Double { min(max(d, 1), 10) }
    private func initStability(_ r: Rating) -> Double { max(w[r.rawValue - 1], 0.1) }
    private func initDifficulty(_ r: Rating) -> Double { clampD(w[4] - exp(w[5] * Double(r.rawValue - 1)) + 1) }

    private func nextDifficulty(_ d: Double, _ r: Rating) -> Double {
        let delta = -w[6] * Double(r.rawValue - 3)
        let damped = d + delta * (10 - d) / 9
        return clampD(w[7] * initDifficulty(.easy) + (1 - w[7]) * damped)
    }

    private func recallStability(d: Double, s: Double, r: Double, rating: Rating) -> Double {
        let hardPenalty = rating == .hard ? w[15] : 1
        let easyBonus = rating == .easy ? w[16] : 1
        return s * (exp(w[8]) * (11 - d) * pow(s, -w[9]) * (exp(w[10] * (1 - r)) - 1) * hardPenalty * easyBonus + 1)
    }

    private func forgetStability(d: Double, s: Double, r: Double) -> Double {
        min(w[11] * pow(d, -w[12]) * (pow(s + 1, w[13]) - 1) * exp(w[14] * (1 - r)), s)
    }

    private func shortTermStability(_ s: Double, _ rating: Rating) -> Double {
        s * exp(w[17] * (Double(rating.rawValue) - 3 + w[18]))
    }

    /// Review cards become due at 04:00 on their due day, so a whole day's reviews are ready each morning.
    static func dueDate(daysFrom now: Date, days: Double) -> Date {
        let cal = Calendar.current
        let day = cal.date(byAdding: .day, value: Int(days), to: cal.startOfDay(for: now)) ?? now
        return cal.date(byAdding: .hour, value: 4, to: day) ?? day
    }

    func schedule(state: CardState, stability: Double, difficulty: Double,
                  lastReview: Date?, now: Date, rating: Rating) -> SchedulingResult {
        let minute: TimeInterval = 60
        switch state {
        case .new:
            let s = initStability(rating)
            let d = initDifficulty(rating)
            switch rating {
            case .again: return .init(state: .learning, stability: s, difficulty: d, due: now + minute, scheduledDays: 0)
            case .hard: return .init(state: .learning, stability: s, difficulty: d, due: now + 10 * minute, scheduledDays: 0)
            case .good, .easy:
                let i = nextInterval(s)
                return .init(state: .review, stability: s, difficulty: d, due: Self.dueDate(daysFrom: now, days: i), scheduledDays: i)
            }
        case .learning, .relearning:
            let s = max(shortTermStability(max(stability, 0.1), rating), 0.1)
            let d = nextDifficulty(difficulty == 0 ? initDifficulty(rating) : difficulty, rating)
            switch rating {
            case .again: return .init(state: state, stability: s, difficulty: d, due: now + minute, scheduledDays: 0)
            case .hard: return .init(state: state, stability: s, difficulty: d, due: now + 10 * minute, scheduledDays: 0)
            case .good, .easy:
                let i = nextInterval(s)
                return .init(state: .review, stability: s, difficulty: d, due: Self.dueDate(daysFrom: now, days: i), scheduledDays: i)
            }
        case .review:
            let elapsed = max(0, now.timeIntervalSince(lastReview ?? now) / 86_400)
            let r = retrievability(elapsedDays: elapsed, stability: stability)
            let d = nextDifficulty(difficulty, rating)
            if rating == .again {
                let s = max(forgetStability(d: difficulty, s: stability, r: r), 0.1)
                return .init(state: .relearning, stability: s, difficulty: d, due: now + 10 * minute, scheduledDays: 0)
            }
            let s = recallStability(d: difficulty, s: stability, r: r, rating: rating)
            let i = nextInterval(s)
            return .init(state: .review, stability: s, difficulty: d, due: Self.dueDate(daysFrom: now, days: i), scheduledDays: i)
        }
    }

    /// Human-readable interval for a rating button, e.g. "10分" / "3天".
    func previewLabel(state: CardState, stability: Double, difficulty: Double, lastReview: Date?,
                      rating: Rating, language: AppLanguage, now: Date = .now) -> String {
        let r = schedule(state: state, stability: stability, difficulty: difficulty, lastReview: lastReview, now: now, rating: rating)
        if r.scheduledDays < 1 {
            let mins = max(1, Int((r.due.timeIntervalSince(now) / 60).rounded()))
            return language.t("\(mins)分钟", "\(mins)m")
        }
        let days = Int(r.scheduledDays)
        if days >= 30 { return language.t("\(days / 30)个月", "\(days / 30)mo") }
        return language.t("\(days)天", "\(days)d")
    }
}
