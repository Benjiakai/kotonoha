import SwiftUI
import SwiftData
import Charts

struct ProgressDashboardView: View {
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @Query(sort: \DailyStat.date, order: .reverse) private var stats: [DailyStat]
    @Query private var attempts: [Attempt]
    @Query(filter: #Predicate<MistakeEntry> { $0.mastered == false }) private var openMistakes: [MistakeEntry]
    @State private var plan: DailyPlan?
    @State private var learned: [ItemKind: Int] = [:]
    @State private var matureN5 = 0
    @State private var n5VocabLearned = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let plan {
                    RoadmapBar(plan: plan, milestones: store.subject?.milestones ?? []).paperCard()
                }
                SectionTitle(text: lang.t("里程碑准备度", "Milestone readiness"))
                readiness.paperCard()
                SectionTitle(text: lang.t("最近 14 天", "Last 14 days"))
                activityChart.paperCard()
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(text: lang.t("薄弱环节", "Weak areas"))
                        weakAreas
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .paperCard()
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(text: lang.t("错题本", "Mistake notebook"))
                        Text(lang.t("\(openMistakes.count) 道待掌握", "\(openMistakes.count) to master"))
                            .font(.title2.weight(.semibold))
                        NavigationLink(lang.t("打开错题本", "Open notebook")) { MistakeNotebookView() }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .paperCard()
                }
            }
            .padding(24)
        }
        .paperBackground()
        .navigationTitle(lang.t("进度", "Progress"))
        .onAppear(perform: refresh)
    }

    private var readiness: some View {
        let n5Total = store.kanji.count + store.vocab(level: "N5").count + store.grammar.count
        let n5Learned = (learned[.kanji] ?? 0) + n5VocabLearned + (learned[.grammar] ?? 0)
        let n5Accuracy = accuracy(source: nil)
        let coverage = n5Total > 0 ? Double(matureN5) / Double(n5Total) : 0
        let score = coverage * 0.7 + n5Accuracy * 0.3
        return VStack(alignment: .leading, spacing: 14) {
            readinessRow(title: lang.t("假名", "Kana"), value: Double(learned[.kana] ?? 0) / Double(max(store.kana.count, 1)),
                         detail: "\(learned[.kana] ?? 0) / \(store.kana.count)")
            readinessRow(title: "JLPT N5", value: score,
                         detail: lang.t("已学 \(n5Learned) / \(n5Total)，稳定掌握 \(matureN5)", "learned \(n5Learned) / \(n5Total), \(matureN5) stable"))
            ForEach((store.subject?.milestones ?? []).dropFirst()) { m in
                readinessRow(title: lang.t(m.title), value: 0,
                             detail: lang.t("计划第 \(m.month) 个月 · 内容包待添加", "Month \(m.month) · content pack coming"))
            }
            Text(lang.t("准备度 = 70% 稳定掌握比例（复习间隔 ≥ 21 天）+ 30% 练习正确率", "Readiness = 70% share of items stable (interval ≥ 21 days) + 30% practice accuracy"))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func readinessRow(title: String, value: Double, detail: String) -> some View {
        HStack(spacing: 16) {
            Text(title).font(.headline).frame(width: 140, alignment: .leading)
            ProgressView(value: min(max(value, 0), 1)).tint(Theme.vermilion)
            Text("\(Int(value * 100))%").monospacedDigit().frame(width: 50, alignment: .trailing)
            Text(detail).font(.caption).foregroundStyle(.secondary).frame(width: 240, alignment: .leading)
        }
    }

    private var activityChart: some View {
        let cal = Calendar.current
        let days: [Date] = (0..<14).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: cal.startOfDay(for: .now)) }
        let byDay = Dictionary(stats.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a })
        let points = days.map { d in DayPoint(date: d, reviews: byDay[DailyStat.dayKey(d)]?.reviews ?? 0) }
        return Chart {
            ForEach(points) { p in
                BarMark(x: .value(lang.t("日期", "Day"), p.date, unit: .day), y: .value(lang.t("复习", "Reviews"), p.reviews))
                    .foregroundStyle(Theme.indigo.opacity(0.7))
            }
        }
        .chartYAxisLabel(lang.t("复习张数", "Reviews"))
        .frame(height: 200)
    }

    private var weakAreas: some View {
        let wrongByTag = Dictionary(grouping: attempts.filter { !$0.correct && $0.source != "practice" }, by: \.tag)
            .map { TagCount(tag: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
            .prefix(5)
        return VStack(alignment: .leading, spacing: 8) {
            if wrongByTag.isEmpty {
                Text(lang.t("还没有错题数据", "No mistakes recorded yet")).foregroundStyle(.secondary)
            }
            ForEach(Array(wrongByTag)) { item in
                HStack {
                    Text(tagTitle(item.tag))
                    Spacer()
                    Text(lang.t("错 \(item.count) 次", "\(item.count) wrong")).foregroundStyle(Theme.vermilion).monospacedDigit()
                }
            }
        }
    }

    private func accuracy(source: String?) -> Double {
        let relevant = attempts.filter { $0.source != "practice" && (source == nil || $0.source == source) }
        guard !relevant.isEmpty else { return 0 }
        return Double(relevant.filter(\.correct).count) / Double(relevant.count)
    }

    private func refresh() {
        guard let subject = store.subject else { return }
        var counts: [ItemKind: Int] = [:]
        for k in ItemKind.newItemSkills { counts[k] = StudyService.introducedIDs(ctx, kind: k).count }
        learned = counts
        n5VocabLearned = StudyService.introducedIDs(ctx, kind: .vocab).filter { $0.hasPrefix("ja.vocab.N5.") }.count
        let mature = (try? ctx.fetch(FetchDescriptor<ReviewCard>(predicate: #Predicate<ReviewCard> { $0.stability >= 21 }))) ?? []
        matureN5 = Set(mature.filter { $0.kind == .kanji || $0.kind == .grammar || $0.contentID.hasPrefix("ja.vocab.N5.") }.map(\.contentID)).count
        plan = StudyPlanner(subject: subject).plan(profile: StudyService.profile(ctx), introduced: counts, doneToday: [:],
                                                   available: [:], dueReviews: 0, hiraganaTotal: 71)
    }

    private func tagTitle(_ t: String) -> String { MistakeNotebookView.tagTitle(t, lang) }
}

/// 错题本: every wrong answer, grouped and filterable, with your own notes.
struct MistakeNotebookView: View {
    @Environment(ContentStore.self) private var store
    @Environment(\.appLanguage) private var lang
    @Query(sort: \MistakeEntry.updatedAt, order: .reverse) private var entries: [MistakeEntry]
    @State private var showMastered = false
    @State private var tag: String = "all"

    static func tagTitle(_ t: String, _ lang: AppLanguage) -> String {
        switch t {
        case "particle": return lang.t("助词", "Particles")
        case "conjugation": return lang.t("动词变形", "Conjugation")
        case "adjective": return lang.t("形容词", "Adjectives")
        case "existence": return lang.t("あります/います", "あります/います")
        case "reason": return lang.t("原因表达", "Reasons")
        case "reading": return lang.t("阅读理解", "Reading")
        case "writing": return lang.t("书写", "Writing")
        case "vocab": return lang.t("词汇", "Vocabulary")
        case "sentence": return lang.t("句子", "Sentences")
        case "grammar": return lang.t("语法句型", "Grammar patterns")
        default: return t
        }
    }

    private var tags: [String] { Array(Set(entries.map(\.tag))).sorted() }
    private var filtered: [MistakeEntry] {
        entries.filter { (showMastered || !$0.mastered) && (tag == "all" || $0.tag == tag) }
    }

    var body: some View {
        List {
            Section {
                Picker(lang.t("类型", "Type"), selection: $tag) {
                    Text(lang.t("全部", "All")).tag("all")
                    ForEach(tags, id: \.self) { t in Text(Self.tagTitle(t, lang)).tag(t) }
                }
                Toggle(lang.t("显示已掌握", "Show mastered"), isOn: $showMastered)
            }
            .listRowBackground(Theme.card)
            Section(lang.t("\(filtered.count) 道题", "\(filtered.count) questions")) {
                if filtered.isEmpty {
                    Text(lang.t("这里会自动收集你答错的题。", "Questions you get wrong will collect here automatically."))
                        .foregroundStyle(.secondary)
                }
                ForEach(filtered) { e in MistakeRow(entry: e) }
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .paperBackground()
        .navigationTitle(lang.t("错题本", "Mistake notebook"))
    }
}

struct MistakeRow: View {
    @Bindable var entry: MistakeEntry
    @Environment(\.appLanguage) private var lang
    @State private var editing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Badge(text: MistakeNotebookView.tagTitle(entry.tag, lang), color: Theme.vermilion)
                if entry.mastered { Badge(text: lang.t("已掌握", "Mastered"), color: Theme.matcha) }
                Spacer()
                Text(lang.t("错 \(entry.timesWrong) 次 · 连对 \(entry.streakRight)/3", "wrong \(entry.timesWrong)× · \(entry.streakRight)/3 right"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text(entry.prompt).font(Theme.mincho(22))
            HStack(spacing: 16) {
                Label(entry.lastWrongAnswer, systemImage: "xmark").foregroundStyle(Theme.vermilion)
                Label(entry.correctAnswer, systemImage: "checkmark").foregroundStyle(Theme.matcha)
            }
            .font(.callout)
            TextField(lang.t("写点笔记…", "Add a note…"), text: $entry.note, axis: .vertical)
                .font(.callout)
                .textFieldStyle(.roundedBorder)
        }
        .padding(.vertical, 6)
    }
}


struct DayPoint: Identifiable {
    var date: Date
    var reviews: Int
    var id: Date { date }
}

struct TagCount: Identifiable {
    var tag: String
    var count: Int
    var id: String { tag }
}
