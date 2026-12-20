import SwiftUI
import SwiftData

struct ExamSession: Hashable {
    var year: Int
    var date: Date
}

/// The exams the plan can aim at. Dates are the usual pattern for each session;
/// the user can always move the date to the official one.
enum ExamPreset: String, CaseIterable, Identifiable {
    case ejuJune, ejuNovember, jlptJuly, jlptDecember, custom
    var id: String { rawValue }

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .ejuJune: return lang.t("EJU 第1回（6月）", "EJU session 1 (June)")
        case .ejuNovember: return lang.t("EJU 第2回（11月）", "EJU session 2 (November)")
        case .jlptJuly: return lang.t("JLPT 7月", "JLPT July")
        case .jlptDecember: return lang.t("JLPT 12月", "JLPT December")
        case .custom: return lang.t("其他 / 自定义日期", "Other / custom date")
        }
    }

    func examName(year: Int, _ lang: AppLanguage) -> String {
        switch self {
        case .ejuJune: return lang.t("\(String(year)) EJU 第1回", "EJU \(String(year)) session 1")
        case .ejuNovember: return lang.t("\(String(year)) EJU 第2回", "EJU \(String(year)) session 2")
        case .jlptJuly: return lang.t("\(String(year)) 年 7 月 JLPT", "JLPT July \(String(year))")
        case .jlptDecember: return lang.t("\(String(year)) 年 12 月 JLPT", "JLPT December \(String(year))")
        case .custom: return ""
        }
    }

    /// Usual date in a given year: EJU June = 3rd Sunday of June, EJU November = 2nd Sunday of November,
    /// JLPT = 1st Sunday of July / December.
    func usualDate(year: Int) -> Date? {
        let (month, nth): (Int, Int)
        switch self {
        case .ejuJune: (month, nth) = (6, 3)
        case .ejuNovember: (month, nth) = (11, 2)
        case .jlptJuly: (month, nth) = (7, 1)
        case .jlptDecember: (month, nth) = (12, 1)
        case .custom: return nil
        }
        var c = DateComponents()
        c.year = year; c.month = month; c.weekday = 1; c.weekdayOrdinal = nth; c.hour = 9
        return Calendar.current.date(from: c)
    }

    /// The next few sessions after `after`.
    func upcoming(after: Date, count: Int = 4) -> [ExamSession] {
        guard self != .custom else { return [] }
        let y0 = Calendar.current.component(.year, from: after)
        let all: [ExamSession] = (y0...(y0 + 5)).compactMap { y in
            guard let d = usualDate(year: y) else { return nil }
            return ExamSession(year: y, date: d)
        }
        return Array(all.filter { $0.date > after }.prefix(count))
    }
}

/// Choose your own exam, exam date and weekly study schedule.
/// Shown once on first launch, and from Settings → 考试与学习计划 at any time.
/// Changes are only written when you tap 保存 / 开始学习; going back discards them.
struct PlanSetupView: View {
    var isFirstRun: Bool = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @Environment(ContentStore.self) private var store
    @AppStorage(SettingsKey.planConfigured) private var planConfigured = false
    @AppStorage(SettingsKey.planRevision) private var planRevision = 0

    @State private var loaded = false
    @State private var preset: ExamPreset = .ejuJune
    @State private var examName = ""
    @State private var startDate = Calendar.current.startOfDay(for: .now)
    @State private var examDate = LearnerProfile.defaultExamDate()
    @State private var minutes: [Int] = [180, 150, 150, 150, 150, 150, 180]   // Sunday first

    /// Monday first, the way the week is usually read in China and Japan.
    private let weekOrder = [1, 2, 3, 4, 5, 6, 0]

    var body: some View {
        Form {
            if isFirstRun {
                Section {
                    Text(lang.t("先告诉我你的考试和每周能学多久。每日的新词、汉字、语法数量会按这个计划自动分配。之后可以随时在 设置 → 考试与学习计划 里修改。",
                                "Tell me your exam and how much time you have each week. Daily quotas for new words, kanji and grammar are worked out from this plan. You can change it any time in Settings → Exam & study plan."))
                        .foregroundStyle(.secondary)
                }
            }
            examSection
            scheduleSection
            previewSection
        }
        .navigationTitle(lang.t("考试与学习计划", "Exam & study plan"))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(isFirstRun ? lang.t("开始学习", "Start") : lang.t("保存", "Save"), action: save)
                    .bold()
                    .disabled(!isValid)
            }
        }
        .interactiveDismissDisabled(isFirstRun)
        .onAppear(perform: load)
    }

    // MARK: Sections

    private var examSection: some View {
        Section {
            Picker(lang.t("考试", "Exam"), selection: $preset) {
                ForEach(ExamPreset.allCases) { p in Text(p.title(lang)).tag(p) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .onChange(of: preset) { _, p in applyPreset(p) }

            let sessions = preset.upcoming(after: startDate)
            if !sessions.isEmpty {
                Picker(lang.t("场次", "Session"), selection: sessionBinding(sessions)) {
                    ForEach(sessions, id: \.year) { s in
                        Text("\(String(s.year))  ·  \(s.date.formatted(date: .abbreviated, time: .omitted))").tag(s.year)
                    }
                }
            }
            DatePicker(lang.t("考试日期", "Exam date"), selection: $examDate,
                       in: earliestExamDate...,
                       displayedComponents: .date)
            TextField(lang.t("考试名称（显示在“今日”页）", "Exam name (shown on Today)"), text: $examName)
        } header: {
            Text(lang.t("目标考试", "Target exam"))
        } footer: {
            Text(lang.t("预设日期是往年的惯例（EJU 6 月第三个、11 月第二个星期日；JLPT 7 月、12 月第一个星期日）。正式日期公布后请在这里核对并修改。",
                        "Preset dates follow the usual pattern (EJU: 3rd Sunday of June, 2nd Sunday of November; JLPT: 1st Sunday of July and December). Check against the official date once it is announced."))
        }
    }

    private var scheduleSection: some View {
        Section {
            DatePicker(lang.t("计划开始日期", "Plan starts"), selection: $startDate, displayedComponents: .date)
            HStack {
                Text(lang.t("快速设置", "Quick fill")).foregroundStyle(.secondary)
                Spacer()
                quickFill(lang.t("轻松", "Light"), weekday: 60, weekend: 90)
                quickFill(lang.t("标准", "Standard"), weekday: 120, weekend: 180)
                quickFill(lang.t("冲刺", "Intensive"), weekday: 180, weekend: 240)
            }
            .buttonStyle(.bordered)
            ForEach(weekOrder, id: \.self) { i in
                Stepper(value: $minutes[i], in: 0...480, step: 15) {
                    HStack {
                        Text(dayName(i))
                        Spacer()
                        Text(minutes[i] == 0 ? lang.t("休息", "Rest") : lang.t("\(minutes[i]) 分钟", "\(minutes[i]) min"))
                            .monospacedDigit()
                            .foregroundStyle(minutes[i] == 0 ? Color.secondary : Color.primary)
                    }
                }
            }
        } header: {
            Text(lang.t("每周学习时间", "Weekly schedule"))
        } footer: {
            Text(lang.t("每周共 \(hoursText(weeklyMinutes)) 小时。设为 0 分钟的那天是休息日：不安排新内容，复习可以照常做。",
                        "\(hoursText(weeklyMinutes)) hours a week. A day set to 0 minutes is a rest day: no new material, reviews still available."))
        }
    }

    private var previewSection: some View {
        Section {
            let days = totalDays
            LabeledContent(lang.t("学习天数", "Days to exam"), value: lang.t("\(days) 天（约 \(monthsText(days)) 个月）", "\(days) days (about \(monthsText(days)) months)"))
            LabeledContent(lang.t("总学习时间（估算）", "Total study time (estimate)"), value: lang.t("约 \(totalHours) 小时", "about \(totalHours) h"))
            if let subject = store.subject {
                let windows = StudyPlanner(subject: subject).phaseWindows(start: startDate, exam: examDate)
                ForEach(windows) { w in
                    LabeledContent(lang.t(w.info.title)) {
                        Text("\(w.start.formatted(.dateTime.year().month().day())) – \(w.end.formatted(.dateTime.year().month().day()))")
                            .monospacedDigit()
                    }
                }
            }
            ForEach(warnings, id: \.self) { w in
                Label(w, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.vermilion)
            }
        } header: {
            Text(lang.t("计划预览", "Plan preview"))
        } footer: {
            Text(lang.t("四个阶段按原 18 个月计划的比例（3 : 6 : 5 : 4）缩放到你的时间。",
                        "The four phases are scaled to your dates in the same proportions as the 18-month plan (3 : 6 : 5 : 4)."))
        }
    }

    // MARK: Helpers

    private func quickFill(_ title: String, weekday: Int, weekend: Int) -> some View {
        Button(title) { minutes = (0..<7).map { ($0 == 0 || $0 == 6) ? weekend : weekday } }
            .font(.callout)
    }

    private func dayName(_ i: Int) -> String {
        let zh = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let en = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        return lang.t(zh[i], en[i])
    }

    private func sessionBinding(_ sessions: [ExamSession]) -> Binding<Int> {
        Binding(
            get: {
                let y = Calendar.current.component(.year, from: examDate)
                return sessions.contains { $0.year == y } ? y : sessions[0].year
            },
            set: { y in
                if let s = sessions.first(where: { $0.year == y }) {
                    examDate = s.date
                    examName = preset.examName(year: y, lang)
                }
            })
    }

    private func applyPreset(_ p: ExamPreset) {
        guard loaded, let first = p.upcoming(after: Calendar.current.date(byAdding: .month, value: 6, to: startDate) ?? startDate).first
                ?? p.upcoming(after: startDate).first else { return }
        examDate = first.date
        examName = p.examName(year: first.year, lang)
    }

    private var weeklyMinutes: Int { minutes.reduce(0, +) }

    private var earliestExamDate: Date {
        Calendar.current.date(byAdding: .day, value: 14, to: startDate) ?? startDate
    }

    private var totalDays: Int {
        let cal = Calendar.current
        return max(0, cal.dateComponents([.day], from: cal.startOfDay(for: startDate), to: cal.startOfDay(for: examDate)).day ?? 0)
    }

    private var totalHours: Int {
        // Walk the actual days so rest days and partial weeks are counted correctly.
        let cal = Calendar.current
        var day = cal.startOfDay(for: startDate)
        var total = 0
        for _ in 0..<min(totalDays, 3_000) {
            total += minutes[cal.component(.weekday, from: day) - 1]
            day = cal.date(byAdding: .day, value: 1, to: day) ?? day
        }
        return total / 60
    }

    private var isValid: Bool { totalDays >= 14 && weeklyMinutes > 0 }

    private var warnings: [String] {
        var w: [String] = []
        if weeklyMinutes == 0 { w.append(lang.t("每周至少要安排一天学习。", "Schedule at least one study day.")) }
        if totalDays < 14 { w.append(lang.t("考试日期至少要在开始日期 14 天之后。", "The exam must be at least 14 days after the start date.")) }
        else if totalDays < 270 {
            w.append(lang.t("不到 9 个月：从零到 EJU/N1 的计划会非常紧，每天的新内容会更多。",
                            "Under 9 months: going from zero to EJU/N1 will be very tight, with more new items each day."))
        }
        if weeklyMinutes > 0 && weeklyMinutes < 420 {
            w.append(lang.t("每周少于 7 小时，可能学不完每日配额（计划会按时间缩减新内容）。",
                            "Under 7 hours a week: daily quotas may be cut to fit your time."))
        }
        return w
    }

    private func hoursText(_ minutes: Int) -> String {
        let h = Double(minutes) / 60
        return h.rounded() == h ? String(Int(h)) : String(format: "%.1f", h)
    }

    private func monthsText(_ days: Int) -> String { String(format: "%.1f", Double(days) / 30.44) }

    private func load() {
        guard !loaded else { return }
        let p = StudyService.profile(ctx)
        startDate = p.startDate
        examDate = p.examDate
        minutes = p.dailyMinutes
        preset = ExamPreset(rawValue: p.examKindRaw) ?? .ejuJune
        examName = p.examName.isEmpty ? preset.examName(year: Calendar.current.component(.year, from: p.examDate), lang) : p.examName
        // Let onChange(of: preset) from the line above settle before user changes apply presets.
        DispatchQueue.main.async { loaded = true }
    }

    private func save() {
        let p = StudyService.profile(ctx)
        p.startDate = Calendar.current.startOfDay(for: startDate)
        p.examDate = examDate
        p.examKindRaw = preset.rawValue
        p.examName = examName.trimmingCharacters(in: .whitespacesAndNewlines)
        p.dailyMinutes = minutes
        try? ctx.save()
        planConfigured = true
        planRevision += 1
        dismiss()
    }
}
