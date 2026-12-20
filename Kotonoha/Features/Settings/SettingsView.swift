import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.language) private var languageRaw = AppLanguage.zh.rawValue
    @AppStorage(SettingsKey.leftHanded) private var leftHanded = false
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @AppStorage(SettingsKey.vocabWritingCards) private var vocabWriting = true
    @State private var profile: LearnerProfile?
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section(lang.t("语言", "Language")) {
                    Picker(lang.t("界面与讲解语言", "App & explanation language"), selection: $languageRaw) {
                        ForEach(AppLanguage.allCases) { l in Text(l.displayName).tag(l.rawValue) }
                    }
                }
                if let profile {
                    ProfileSection(profile: profile)
                }
                Section("Apple Pencil") {
                    Toggle(lang.t("只用 Pencil 书写（手指用于滚动）", "Pencil-only writing (fingers scroll)"), isOn: $pencilOnly)
                    Toggle(lang.t("左手书写（工具放右侧）", "Left-handed layout"), isOn: $leftHanded)
                    Toggle(lang.t("复习时加入单词书写卡", "Word-writing cards in reviews"), isOn: $vocabWriting)
                }
                Section {
                    Button(lang.t("重置全部学习进度", "Reset all progress"), role: .destructive) { confirmReset = true }
                } footer: {
                    Text(lang.t("所有数据只保存在这台 iPad 上，离线可用。", "All data stays on this iPad and works offline."))
                }
                Section(lang.t("致谢", "Credits")) {
                    Text(lang.t("笔顺数据：KanjiVG（CC BY-SA 3.0, Ulrich Apel）。音调数据：Kanjium（CC BY-SA 4.0）。词表：open-anki-jlpt-decks（MIT）。",
                                "Stroke data: KanjiVG (CC BY-SA 3.0, Ulrich Apel). Pitch accents: Kanjium (CC BY-SA 4.0). Word lists: open-anki-jlpt-decks (MIT)."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(lang.t("设置", "Settings"))
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(lang.t("完成", "Done")) { try? ctx.save(); dismiss() } } }
            .onAppear { profile = StudyService.profile(ctx) }
            .confirmationDialog(lang.t("确定要删除所有进度吗？此操作不可撤销。", "Delete all progress? This can't be undone."),
                                isPresented: $confirmReset, titleVisibility: .visible) {
                Button(lang.t("删除所有进度", "Delete all progress"), role: .destructive) { StudyService.resetAllProgress(ctx) }
            }
        }
    }
}

private struct ProfileSection: View {
    @Bindable var profile: LearnerProfile
    @Environment(\.appLanguage) private var lang

    var body: some View {
        Section {
            NavigationLink {
                PlanSetupView()
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.examName.isEmpty ? lang.t("目标考试", "Target exam") : profile.examName).font(.headline)
                    Text(lang.t("考试日期 \(profile.examDate.formatted(date: .long, time: .omitted)) · 每周 \(profile.weeklyMinutes / 60) 小时",
                                "Exam \(profile.examDate.formatted(date: .long, time: .omitted)) · \(profile.weeklyMinutes / 60) h a week"))
                        .font(.callout).foregroundStyle(.secondary)
                    Text(scheduleSummary).font(.footnote).foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading) {
                Text(lang.t("目标记忆保持率 \(Int(profile.targetRetention * 100))%", "Target retention \(Int(profile.targetRetention * 100))%"))
                Slider(value: $profile.targetRetention, in: 0.8...0.95, step: 0.01)
            }
        } header: {
            Text(lang.t("考试与学习计划", "Exam & study plan"))
        } footer: {
            Text(lang.t("点上面一行可以换考试、改日期和每周每天的学习时间。每日配额会按你的计划自动重新计算。",
                        "Tap the row above to change the exam, its date and how long you study each day. Daily quotas are recalculated from your plan."))
        }
    }

    /// e.g. "一 120 · 二 120 · … · 日 休"
    private var scheduleSummary: String {
        let m = profile.dailyMinutes
        let zh = ["日", "一", "二", "三", "四", "五", "六"]
        let en = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return [1, 2, 3, 4, 5, 6, 0].map { i in
            let day = lang.t(zh[i], en[i])
            return m[i] == 0 ? day + " " + lang.t("休", "rest") : "\(day) \(m[i])"
        }.joined(separator: " · ")
    }
}
