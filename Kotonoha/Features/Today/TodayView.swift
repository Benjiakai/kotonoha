import SwiftUI
import SwiftData

/// The 18-month roadmap drawn as four phase bands with today's marker and milestones.
struct RoadmapBar: View {
    let plan: DailyPlan
    let milestones: [MilestoneInfo]
    @Environment(\.appLanguage) private var lang
    private let colors: [Color] = [Theme.indigo, Theme.matcha, Theme.gold, Theme.vermilion]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { geo in
                let w = geo.size.width
                let total = Double(max(plan.totalDays, 1))
                let start = plan.phases.first?.start ?? .now
                ZStack(alignment: .topLeading) {
                    ForEach(plan.phases) { p in
                        let x0 = w * CGFloat(p.start.timeIntervalSince(start) / 86_400 / total)
                        let x1 = w * CGFloat(p.end.timeIntervalSince(start) / 86_400 / total)
                        let active = plan.currentPhase?.id == p.id
                        RoundedRectangle(cornerRadius: 6)
                            .fill(colors[p.index % colors.count].opacity(active ? 0.85 : 0.3))
                            .frame(width: max(0, x1 - x0 - 3), height: 18)
                            .offset(x: x0, y: 20)
                    }
                    ForEach(milestones) { m in
                        let x = w * CGFloat(Double(m.month) / 18.0)
                        VStack(spacing: 2) {
                            Text(lang.t(m.title)).font(.caption2).foregroundStyle(.secondary).fixedSize()
                            Rectangle().fill(Color.secondary.opacity(0.5)).frame(width: 1, height: 26)
                        }
                        .offset(x: x - 20, y: -6)
                    }
                    let tx = w * CGFloat(plan.progress)
                    VStack(spacing: 0) {
                        Image(systemName: "arrowtriangle.down.fill").font(.caption).foregroundStyle(Theme.vermilion)
                        Rectangle().fill(Theme.vermilion).frame(width: 2, height: 30)
                    }
                    .offset(x: tx - 6, y: 6)
                }
            }
            .frame(height: 52)
            HStack {
                ForEach(plan.phases) { p in
                    HStack(spacing: 6) {
                        Circle().fill(colors[p.index % colors.count]).frame(width: 8, height: 8)
                        Text(lang.t(p.info.title)).font(.caption).foregroundStyle(plan.currentPhase?.id == p.id ? Color.primary : Color.secondary)
                    }
                    if p.index < plan.phases.count - 1 { Spacer(minLength: 8) }
                }
            }
        }
    }
}

struct TodayView: View {
    @Environment(ContentStore.self) private var store
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang

    @State private var plan: DailyPlan?
    @State private var introduced: [ItemKind: Set<String>] = [:]
    @State private var streak = 0
    @State private var minutesToday = 0
    @State private var reviewing = false
    @State private var learning: LearnRequest?
    @State private var exercising = false
    @State private var showSettings = false
    @State private var examName = ""
    @AppStorage(SettingsKey.planRevision) private var planRevision = 0

    struct LearnRequest: Identifiable { let id = UUID(); let kind: ItemKind; let ids: [String] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let err = store.loadError {
                    Label(err, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.vermilion).paperCard()
                }
                if let plan {
                    header(plan)
                    RoadmapBar(plan: plan, milestones: store.subject?.milestones ?? []).paperCard()
                    SectionTitle(text: lang.t("今日任务", "Today's plan"))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16)], spacing: 16) {
                        reviewTile(plan)
                        ForEach(ItemKind.newItemSkills) { kind in newTile(kind, plan: plan) }
                        practiceTile
                    }
                    budgetNote(plan)
                }
            }
            .padding(24)
        }
        .paperBackground()
        .navigationTitle(lang.t("今日", "Today"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
            }
        }
        .onAppear(perform: refresh)
        .onChange(of: planRevision) { _, _ in refresh() }
        .fullScreenCover(isPresented: $reviewing, onDismiss: refresh) { ReviewSessionView() }
        .fullScreenCover(item: $learning, onDismiss: refresh) { r in LearnSessionView(kind: r.kind, ids: r.ids) }
        .fullScreenCover(isPresented: $exercising, onDismiss: refresh) {
            ExerciseSessionView(title: lang.t("今日练习", "Today's drill"), exercises: dailyExercises)
        }
        .sheet(isPresented: $showSettings, onDismiss: refresh) { SettingsView() }
    }

    // MARK: Sections

    private func header(_ plan: DailyPlan) -> some View {
        HStack(alignment: .bottom, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text(examName.isEmpty ? lang.t("距离考试", "Days to exam") : lang.t("距离 \(examName)", "Days to \(examName)"))
                    .font(.headline).foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(plan.daysToExam)").font(.system(size: 64, weight: .semibold, design: .serif)).monospacedDigit()
                    Text(lang.t("天", "days")).font(.title2).foregroundStyle(.secondary)
                }
                Text(lang.t("第 \(plan.dayNumber) 天 / 共 \(plan.totalDays) 天 · ", "Day \(plan.dayNumber) of \(plan.totalDays) · ")
                     + lang.t(plan.currentPhase?.info.title ?? LocalizedText(zh: "", en: "")))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Label(lang.t("连续 \(streak) 天", "\(streak)-day streak"), systemImage: "flame.fill")
                    .font(.headline).foregroundStyle(streak > 0 ? Theme.vermilion : .secondary)
                Text(lang.t("今天已学习 \(minutesToday) 分钟", "\(minutesToday) min studied today"))
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
    }

    private func reviewTile(_ plan: DailyPlan) -> some View {
        Tile(title: lang.t("复习", "Reviews"), icon: "arrow.triangle.2.circlepath", color: Theme.indigo) {
            Text("\(plan.dueReviews)").font(.system(size: 40, weight: .semibold, design: .serif)).monospacedDigit()
            Text(plan.dueReviews > 0 ? lang.t("张卡片到期 · 约 \(plan.estimatedReviewMinutes) 分钟", "cards due · about \(plan.estimatedReviewMinutes) min")
                                     : lang.t("没有到期的卡片", "Nothing due"))
                .foregroundStyle(.secondary)
            Button(lang.t("开始复习", "Start review")) { reviewing = true }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(plan.dueReviews == 0)
        }
    }

    private func newTile(_ kind: ItemKind, plan: DailyPlan) -> some View {
        let remaining = plan.remainingNew(kind)
        let done = plan.doneToday[kind] ?? 0
        let quota = plan.newQuota[kind] ?? 0
        let locked = kind != .kana && !plan.kanaGateOpen
        let next = nextIDs(kind, count: max(remaining, 0))
        let learnedTotal = introduced[kind]?.count ?? 0
        let available = store.orderedIDs(kind).count
        return Tile(title: newTitle(kind), icon: icon(kind), color: Theme.color(for: kind)) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(done)").font(.system(size: 40, weight: .semibold, design: .serif)).monospacedDigit()
                Text("/ \(quota)").font(.title3).foregroundStyle(.secondary)
            }
            Text(lang.t("已学 \(learnedTotal) / 内容包 \(available)", "Learned \(learnedTotal) of \(available) in pack"))
                .font(.callout).foregroundStyle(.secondary)
            if locked {
                Label(lang.t("先学完平假名再开始", "Unlocks after hiragana"), systemImage: "lock")
                    .font(.callout).foregroundStyle(.secondary)
            } else if next.isEmpty {
                Text(remaining == 0 && quota > 0 ? lang.t("今日目标已完成 ✓", "Done for today ✓")
                     : plan.isRestDay ? lang.t("今天休息", "Rest day")
                     : lang.t("内容包已学完", "Pack finished"))
                    .font(.callout).foregroundStyle(Theme.matcha)
                let extra = nextIDs(kind, count: 5)
                if !extra.isEmpty {
                    Button(lang.t("再学 5 个", "Learn 5 more")) { learning = LearnRequest(kind: kind, ids: extra) }
                        .buttonStyle(SecondaryButtonStyle())
                }
            } else {
                Button(lang.t("学习 \(next.count) 个", "Learn \(next.count)")) { learning = LearnRequest(kind: kind, ids: next) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    private var practiceTile: some View {
        Tile(title: lang.t("练习", "Practice"), icon: "pencil.and.list.clipboard", color: .purple) {
            Text(lang.t("10 道语法与助词题，错题自动进入错题本", "10 grammar & particle questions; mistakes go to your notebook"))
                .foregroundStyle(.secondary)
            Button(lang.t("开始练习", "Start drill")) { exercising = true }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(store.exercises.isEmpty)
        }
    }

    @ViewBuilder
    private func budgetNote(_ plan: DailyPlan) -> some View {
        if plan.isRestDay {
            Text(lang.t("今天是你计划里的休息日：不安排新内容。想复习的话，到期卡片照常可以做。",
                        "Today is a rest day in your schedule: no new material. Due reviews are still there if you want them."))
                .font(.footnote).foregroundStyle(.secondary)
        } else {
            Text(lang.t("今日时间预算 \(plan.budgetMinutes) 分钟：先复习（约 \(plan.estimatedReviewMinutes) 分钟），再学新内容，最后阅读与练习。",
                    "Today's budget: \(plan.budgetMinutes) min. Reviews first (about \(plan.estimatedReviewMinutes) min), then new items, then reading and practice."))
            .font(.footnote).foregroundStyle(.secondary)
        }
    }

    // MARK: Data

    private var dailyExercises: [Exercise] {
        // Same set all day, different each day.
        let day = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        var rng = SeededGenerator(seed: UInt64(day))
        return Array(store.exercises.shuffled(using: &rng).prefix(10))
    }

    private func nextIDs(_ kind: ItemKind, count: Int) -> [String] {
        guard count > 0 else { return [] }
        let known = introduced[kind] ?? []
        return Array(store.orderedIDs(kind).filter { !known.contains($0) }.prefix(count))
    }

    private func refresh() {
        guard let subject = store.subject else { return }
        let profile = StudyService.profile(ctx)
        examName = profile.examName
        StudyService.ensureVocabWritingCards(ctx)
        var intro: [ItemKind: Set<String>] = [:]
        var counts: [ItemKind: Int] = [:]
        var available: [ItemKind: Int] = [:]
        for k in ItemKind.newItemSkills {
            let ids = StudyService.introducedIDs(ctx, kind: k)
            intro[k] = ids
            counts[k] = ids.count
            available[k] = max(0, store.orderedIDs(k).count - ids.count)
        }
        introduced = intro
        let stat = StudyService.stat(ctx)
        var done: [ItemKind: Int] = [:]
        for k in ItemKind.newItemSkills { done[k] = stat.newCount(k) }
        let hiragana = store.kana.filter { $0.script == "hiragana" }.count
        plan = StudyPlanner(subject: subject).plan(profile: profile, introduced: counts, doneToday: done,
                                                    available: available, dueReviews: StudyService.dueCount(ctx),
                                                    hiraganaTotal: hiragana)
        streak = StudyService.streak(ctx)
        minutesToday = stat.seconds / 60
        try? ctx.save()
    }

    private func newTitle(_ k: ItemKind) -> String {
        switch k {
        case .kana: return lang.t("新假名", "New kana")
        case .kanji: return lang.t("新汉字", "New kanji")
        case .vocab: return lang.t("新词汇", "New words")
        case .grammar: return lang.t("新语法", "New grammar")
        default: return ""
        }
    }

    private func icon(_ k: ItemKind) -> String {
        switch k {
        case .kana: return "character.textbox.ja"
        case .kanji: return "paintbrush.pointed"
        case .vocab: return "text.book.closed"
        case .grammar: return "list.bullet.indent"
        default: return "circle"
        }
    }
}

struct Tile<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    let content: Content

    init(title: String, icon: String, color: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.color = color
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(color)
            content
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        .paperCard()
    }
}

/// Deterministic shuffle so the daily drill is stable within a day.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
