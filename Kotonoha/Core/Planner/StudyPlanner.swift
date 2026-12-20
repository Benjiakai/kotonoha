import Foundation

struct PhaseWindow: Identifiable, Hashable {
    var id: String { info.id }
    var index: Int
    var info: PhaseInfo
    var start: Date
    var end: Date
}

struct DailyPlan {
    var totalDays: Int
    var dayNumber: Int              // 1-based day of the plan
    var daysToExam: Int
    var phases: [PhaseWindow]
    var currentPhase: PhaseWindow?
    var budgetMinutes: Int
    var isRestDay: Bool             // the user's schedule has 0 minutes today
    var dueReviews: Int
    var estimatedReviewMinutes: Int
    var newQuota: [ItemKind: Int]   // new items to learn today (before subtracting what's done)
    var doneToday: [ItemKind: Int]
    var kanaGateOpen: Bool
    var availableNew: [ItemKind: Int]

    func remainingNew(_ kind: ItemKind) -> Int { max(0, (newQuota[kind] ?? 0) - (doneToday[kind] ?? 0)) }
    var progress: Double { totalDays > 0 ? min(1, Double(dayNumber) / Double(totalDays)) : 0 }
}

/// Turns the exam date, daily time and what you've learned into today's quotas.
struct StudyPlanner {
    static let kanaDeadlineDays = 14
    static let minutesPerNew: [ItemKind: Double] = [.kana: 0.75, .kanji: 1.5, .vocab: 0.5, .grammar: 4]
    static let secondsPerReview: Double = 10

    var subject: SubjectManifest

    func phaseWindows(start: Date, exam: Date) -> [PhaseWindow] {
        let cal = Calendar.current
        let s = cal.startOfDay(for: start)
        let total = max(1, cal.dateComponents([.day], from: s, to: cal.startOfDay(for: exam)).day ?? 1)
        let totalMonths = max(1, subject.phases.reduce(0) { $0 + $1.months })
        var windows: [PhaseWindow] = []
        var cursor = s
        var usedMonths = 0
        for (i, p) in subject.phases.enumerated() {
            usedMonths += p.months
            let endDay = Int((Double(total) * Double(usedMonths) / Double(totalMonths)).rounded())
            let end = cal.date(byAdding: .day, value: endDay, to: s) ?? cursor
            windows.append(PhaseWindow(index: i, info: p, start: cursor, end: end))
            cursor = end
        }
        return windows
    }

    func plan(profile: LearnerProfile, introduced: [ItemKind: Int], doneToday: [ItemKind: Int],
              available: [ItemKind: Int], dueReviews: Int, hiraganaTotal: Int, now: Date = .now) -> DailyPlan {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let start = cal.startOfDay(for: profile.startDate)
        let exam = cal.startOfDay(for: profile.examDate)
        let totalDays = max(1, cal.dateComponents([.day], from: start, to: exam).day ?? 1)
        let dayIndex = max(0, cal.dateComponents([.day], from: start, to: today).day ?? 0)
        let daysToExam = max(0, cal.dateComponents([.day], from: today, to: exam).day ?? 0)
        let windows = phaseWindows(start: start, exam: exam)
        let current = windows.first { today >= $0.start && today < $0.end } ?? windows.last

        let budget = profile.minutes(on: today)
        let isRestDay = budget == 0
        let reviewMinutes = Int((Double(dueReviews) * Self.secondsPerReview / 60).rounded(.up))

        let kanaGateOpen = (introduced[.kana] ?? 0) >= hiraganaTotal

        var quota: [ItemKind: Int] = [:]
        for kind in ItemKind.newItemSkills {
            let have = introduced[kind] ?? 0
            let left = available[kind] ?? 0   // items in the pack not yet introduced
            var q = 0
            if kind == .kana {
                let target = subject.phases.first?.targets["kana"] ?? 142
                let daysLeft = max(1, Self.kanaDeadlineDays - dayIndex)
                q = Int((Double(max(0, target - have)) / Double(daysLeft)).rounded(.up))
                q = max(q, have < target ? 5 : 0)
            } else if kanaGateOpen, let current {
                let key = kind.rawValue
                let cumulative = windows.prefix(through: current.index).reduce(0) { $0 + ($1.info.targets[key] ?? 0) }
                let phaseTarget = current.info.targets[key] ?? 0
                let phaseDays = max(1, cal.dateComponents([.day], from: current.start, to: current.end).day ?? 1)
                let daysLeft = max(1, cal.dateComponents([.day], from: today, to: current.end).day ?? 1)
                let baseline = Double(phaseTarget) / Double(phaseDays)
                let needed = Double(max(0, cumulative - have)) / Double(daysLeft)
                q = Int(min(needed, baseline * 1.3).rounded(.up))
            }
            quota[kind] = min(q, left + (doneToday[kind] ?? 0))
        }

        // Fit new material into the time budget: reviews first, new items get what's left.
        let newMinutes = ItemKind.newItemSkills.reduce(0.0) { $0 + Double(quota[$1] ?? 0) * (Self.minutesPerNew[$1] ?? 1) }
        let room = max(0, Double(budget) * 0.85 - Double(reviewMinutes))
        if isRestDay {
            // Rest day in the user's schedule: no new material is assigned (reviews can still be done).
            for kind in ItemKind.newItemSkills { quota[kind] = min(quota[kind] ?? 0, doneToday[kind] ?? 0) }
        } else if newMinutes > room, newMinutes > 0 {
            let scale = room / newMinutes
            for kind in ItemKind.newItemSkills {
                let q = quota[kind] ?? 0
                quota[kind] = q > 0 ? max(1, Int((Double(q) * scale).rounded(.down))) : 0
            }
        }

        return DailyPlan(totalDays: totalDays, dayNumber: dayIndex + 1, daysToExam: daysToExam, phases: windows,
                         currentPhase: current, budgetMinutes: budget, isRestDay: isRestDay, dueReviews: dueReviews,
                         estimatedReviewMinutes: reviewMinutes, newQuota: quota, doneToday: doneToday,
                         kanaGateOpen: kanaGateOpen, availableNew: available)
    }
}
