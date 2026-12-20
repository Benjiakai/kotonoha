import SwiftUI

enum AppTab: String, Hashable {
    case today, review, kanaKanji, vocabGrammar, reading, exams, progress
}

struct RootView: View {
    @Environment(\.appLanguage) private var lang
    @State private var tab: AppTab = .today
    @AppStorage(SettingsKey.planConfigured) private var planConfigured = false

    var body: some View {
        TabView(selection: $tab) {
            Tab(lang.t("今日", "Today"), systemImage: "sun.horizon", value: AppTab.today) {
                NavigationStack { TodayView() }
            }
            Tab(lang.t("复习", "Review"), systemImage: "arrow.triangle.2.circlepath", value: AppTab.review) {
                NavigationStack { ReviewHomeView() }
            }
            Tab(lang.t("假名与汉字", "Kana & Kanji"), systemImage: "paintbrush.pointed", value: AppTab.kanaKanji) {
                NavigationStack { KanaKanjiView() }
            }
            Tab(lang.t("词汇与语法", "Vocab & Grammar"), systemImage: "text.book.closed", value: AppTab.vocabGrammar) {
                NavigationStack { VocabGrammarView() }
            }
            Tab(lang.t("阅读与听力", "Reading & Listening"), systemImage: "book.pages", value: AppTab.reading) {
                NavigationStack { PassageListView() }
            }
            Tab(lang.t("考试与写作", "Exams & Writing"), systemImage: "doc.text.magnifyingglass", value: AppTab.exams) {
                NavigationStack { ExamsView() }
            }
            Tab(lang.t("进度", "Progress"), systemImage: "chart.line.uptrend.xyaxis", value: AppTab.progress) {
                NavigationStack { ProgressDashboardView() }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Theme.vermilion)
        // First launch: choose your own exam, date and weekly schedule before the plan starts.
        .fullScreenCover(isPresented: Binding(get: { !planConfigured }, set: { if !$0 { planConfigured = true } })) {
            NavigationStack { PlanSetupView(isFirstRun: true) }
        }
    }
}

/// 复习 tab: due cards by type, start all or one type.
struct ReviewHomeView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @State private var counts: [ItemKind: Int] = [:]
    @State private var session: SessionRequest?

    struct SessionRequest: Identifiable { let id = UUID(); let kind: ItemKind? }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                let total = counts.values.reduce(0, +)
                HStack(alignment: .firstTextBaseline) {
                    Text("\(total)").font(.system(size: 64, weight: .semibold, design: .serif)).monospacedDigit()
                    Text(lang.t("张卡片到期", "cards due")).font(.title2).foregroundStyle(.secondary)
                    Spacer()
                    Button(lang.t("全部复习", "Review all")) { session = SessionRequest(kind: nil) }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(total == 0)
                }
                Text(lang.t("词汇、汉字、语法和错题合在一个队列里，交替出现。", "Vocab, kanji, grammar and mistakes share one interleaved queue."))
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                    ForEach([ItemKind.kana, .kanji, .vocab, .grammar, .exercise, .passageQuestion]) { k in
                        let n = counts[k] ?? 0
                        Button { session = SessionRequest(kind: k) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(title(k)).font(.headline).foregroundStyle(Theme.color(for: k))
                                Text("\(n)").font(.system(size: 36, weight: .semibold, design: .serif)).monospacedDigit()
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .paperCard()
                        }
                        .buttonStyle(.plain)
                        .disabled(n == 0)
                    }
                }
            }
            .padding(24)
        }
        .paperBackground()
        .navigationTitle(lang.t("复习", "Review"))
        .onAppear(perform: refresh)
        .fullScreenCover(item: $session, onDismiss: refresh) { s in ReviewSessionView(filterKind: s.kind) }
    }

    private func refresh() {
        var c: [ItemKind: Int] = [:]
        for card in StudyService.dueCards(ctx, limit: 2000) { c[card.kind, default: 0] += 1 }
        counts = c
    }

    private func title(_ k: ItemKind) -> String {
        switch k {
        case .kana: return lang.t("假名", "Kana")
        case .kanji: return lang.t("汉字", "Kanji")
        case .vocab: return lang.t("词汇", "Vocabulary")
        case .grammar: return lang.t("语法", "Grammar")
        case .exercise: return lang.t("错题（练习）", "Mistakes: exercises")
        case .passageQuestion: return lang.t("错题（阅读）", "Mistakes: reading")
        }
    }
}
