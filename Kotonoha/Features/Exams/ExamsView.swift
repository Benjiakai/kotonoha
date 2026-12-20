import SwiftUI

/// 考试与写作 tab. Mock exams and 原稿用紙 essays arrive in Milestone 6; this screen shows what's coming.
struct ExamsView: View {
    @Environment(\.appLanguage) private var lang

    private var planned: [PlannedFeature] {[
        PlannedFeature(icon: "timer", title:  lang.t("JLPT / EJU 计时模考", "Timed JLPT / EJU mocks"), lang.t("左边文章、右边题目与草稿纸，自动计时与评分", "Passage left, questions and scratchpad right, timed and scored")),
        PlannedFeature(icon: "square.grid.3x3", title:  lang.t("原稿用紙作文", "Genkōyōshi essays"), lang.t("EJU 記述与小論文，横写/竖写稿纸，自动字数统计", "EJU 記述 and 小論文 on manuscript paper with character count")),
        PlannedFeature(icon: "doc.text", title:  lang.t("志望理由書", "Statement of purpose"), lang.t("分段模板与范文结构", "Section templates and model structure")),
        PlannedFeature(icon: "person.2.wave.2", title:  lang.t("面试问答", "Interview practice"), lang.t("常见问题、录音回放与自评", "Common questions, record and replay, self-rating"))
    ]}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(lang.t("这一部分在里程碑 M6 构建。现在请先完成第一阶段（假名、N5 汉字与语法）。",
                            "This area is built in Milestone 6. For now, focus on Phase 1 (kana, N5 kanji and grammar)."))
                    .foregroundStyle(.secondary)
                ForEach(planned) { item in
                    HStack(alignment: .top, spacing: 16) {
                        Image(systemName: item.icon).font(.title2).foregroundStyle(Theme.vermilion).frame(width: 36)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title).font(.headline)
                            Text(item.detail).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Badge(text: "M6", color: .secondary)
                    }
                    .paperCard()
                }
            }
            .padding(24)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .paperBackground()
        .navigationTitle(lang.t("考试与写作", "Exams & Writing"))
    }
}

struct PlannedFeature: Identifiable {
    let icon: String
    let title: String
    let detail: String
    var id: String { icon }
    init(icon: String, title: String, _ detail: String) {
        self.icon = icon
        self.title = title
        self.detail = detail
    }
}
