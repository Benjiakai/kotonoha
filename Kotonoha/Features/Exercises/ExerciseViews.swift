import SwiftUI
import SwiftData

/// One exercise: multiple choice by tapping, or fill-in-the-blank by keyboard or Apple Pencil.
struct ExerciseQuestionView: View {
    let exercise: Exercise
    /// (correct, the user's answer, how it was entered)
    var onAnswered: (Bool, String, InputMode) -> Void

    @Environment(\.appLanguage) private var lang
    @AppStorage(SettingsKey.pencilOnly) private var pencilOnly = true
    @State private var mode: InputMode = .handwritten
    @State private var typed = ""
    @State private var chosen: Int?
    @State private var answered: Bool?
    @State private var recognized: [String] = []
    @State private var recognizing = false
    @State private var needsSelfCheck = false
    @State private var ink = InkController(penWidth: 5)

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(exercise.prompt)
                .font(Theme.mincho(30))
                .frame(maxWidth: .infinity, alignment: .leading)

            if exercise.isMultipleChoice {
                choices
            } else {
                fillBlank
            }

            if let answered {
                VStack(alignment: .leading, spacing: 8) {
                    Label(answered ? lang.t("正确！", "Correct!") : lang.t("正确答案：", "Answer: ") + exercise.correctAnswerText,
                          systemImage: answered ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(answered ? Theme.matcha : Theme.vermilion)
                    Text(lang.t(exercise.explanation)).foregroundStyle(.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background((answered ? Theme.matcha : Theme.vermilion).opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .onAppear { ink.pencilOnly = pencilOnly }
    }

    private var choices: some View {
        let options = exercise.options ?? []
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 12)], spacing: 12) {
            ForEach(options.indices, id: \.self) { i in
                Button {
                    guard answered == nil else { return }
                    chosen = i
                    finish(i == exercise.answer, options[i], .tapped)
                } label: {
                    Text(options[i])
                        .font(Theme.mincho(24))
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(optionColor(i).opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(optionColor(i).opacity(0.6)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func optionColor(_ i: Int) -> Color {
        guard answered != nil else { return .secondary }
        if i == exercise.answer { return Theme.matcha }
        if i == chosen { return Theme.vermilion }
        return .secondary
    }

    @ViewBuilder private var fillBlank: some View {
        Picker("", selection: $mode) {
            Text(lang.t("手写", "Handwrite")).tag(InputMode.handwritten)
            Text(lang.t("键盘", "Keyboard")).tag(InputMode.typed)
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 300)
        .disabled(answered != nil)

        if mode == .typed {
            HStack {
                TextField(lang.t("输入答案", "Type your answer"), text: $typed)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(Theme.mincho(26))
                    .padding(12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.rule))
                    .onSubmit(checkTyped)
                Button(lang.t("检查", "Check"), action: checkTyped)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(typed.isEmpty || answered != nil)
            }
        } else {
            AnswerPad(controller: ink)
            HStack(spacing: 12) {
                ToolPalette(controller: ink, tools: [.pen, .eraser])
                Spacer()
                if needsSelfCheck && answered == nil {
                    Button(lang.t("我写错了", "I got it wrong")) { finish(false, recognized.first ?? "✍︎", .selfGraded) }
                        .buttonStyle(SecondaryButtonStyle())
                    Button(lang.t("我写对了", "I got it right")) { finish(true, exercise.correctAnswerText, .selfGraded) }
                        .buttonStyle(PrimaryButtonStyle())
                } else {
                    Button {
                        Task { await checkHandwriting() }
                    } label: {
                        if recognizing { ProgressView() } else { Text(lang.t("识别并检查", "Recognize & check")) }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(ink.strokeCount == 0 || answered != nil)
                }
            }
            if needsSelfCheck && answered == nil {
                VStack(alignment: .leading, spacing: 4) {
                    Text(recognized.isEmpty ? lang.t("没能识别手写内容。", "Couldn't read the handwriting.")
                                            : lang.t("识别为：", "Read as: ") + recognized.joined(separator: " / "))
                        .foregroundStyle(.secondary)
                    Text(lang.t("对照答案自评：", "Compare and grade yourself: ") + exercise.correctAnswerText)
                        .font(.headline)
                }
            }
        }
    }

    private func checkTyped() {
        guard answered == nil, !typed.isEmpty else { return }
        finish(exercise.isCorrect(typed), typed, .typed)
    }

    private func checkHandwriting() async {
        recognizing = true
        let candidates = await HandwritingRecognizer.recognize(ink.drawing)
        recognizing = false
        recognized = candidates
        if let hit = candidates.first(where: { exercise.isCorrect($0) }) {
            finish(true, hit, .handwritten)
        } else {
            // Recognition is imperfect for handwriting, so let the learner judge against the answer.
            needsSelfCheck = true
        }
    }

    private func finish(_ ok: Bool, _ answer: String, _ m: InputMode) {
        answered = ok
        onAnswered(ok, answer, m)
    }
}

/// A multiple-choice question about a reading passage.
struct PassageQuestionView: View {
    let question: PassageQuestion
    var onAnswered: (Bool, String) -> Void
    @State private var chosen: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(question.prompt).font(Theme.mincho(22))
            ForEach(question.options.indices, id: \.self) { i in
                Button {
                    guard chosen == nil else { return }
                    chosen = i
                    onAnswered(i == question.answer, question.options[i])
                } label: {
                    HStack {
                        Text("\(i + 1).").foregroundStyle(.secondary).monospacedDigit()
                        Text(question.options[i]).font(Theme.mincho(19))
                        Spacer()
                        if chosen != nil && i == question.answer { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.matcha) }
                        if chosen == i && i != question.answer { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.vermilion) }
                    }
                    .padding(12)
                    .background(color(i).opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func color(_ i: Int) -> Color {
        guard let chosen else { return .secondary }
        if i == question.answer { return Theme.matcha }
        if i == chosen { return Theme.vermilion }
        return .secondary
    }
}

/// Works through a list of exercises and records every answer (wrong ones go to the 错题本).
struct ExerciseSessionView: View {
    let title: String
    let exercises: [Exercise]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var ctx
    @Environment(\.appLanguage) private var lang
    @State private var index = 0
    @State private var answered = false
    @State private var correct = 0
    @State private var started = Date.now

    var body: some View {
        NavigationStack {
            Group {
                if exercises.indices.contains(index) {
                    let ex = exercises[index]
                    ScrollView {
                        VStack(spacing: 20) {
                            ProgressView(value: Double(index), total: Double(exercises.count)).tint(Theme.vermilion)
                            ExerciseQuestionView(exercise: ex) { ok, answer, _ in
                                answered = true
                                if ok { correct += 1 }
                                StudyService.recordAttempt(ctx, contentID: ex.id, source: "exercise", correct: ok,
                                                           userAnswer: answer, correctAnswer: ex.correctAnswerText,
                                                           tag: ex.tag, prompt: ex.prompt)
                            }
                            .id(ex.id)
                            .paperCard(padding: 28)
                            if answered {
                                Button(index + 1 < exercises.count ? lang.t("下一题", "Next") : lang.t("查看结果", "See results")) {
                                    index += 1
                                    answered = false
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                        }
                        .frame(maxWidth: 820)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 60)).foregroundStyle(Theme.matcha)
                        Text(lang.t("完成！\(correct) / \(exercises.count) 正确", "Done! \(correct) / \(exercises.count) correct"))
                            .font(.title2.weight(.semibold))
                        if correct < exercises.count {
                            Text(lang.t("错题已加入错题本，明天会出现在复习里。", "Mistakes were added to your notebook and come back tomorrow."))
                                .foregroundStyle(.secondary)
                        }
                        Button(lang.t("完成", "Done")) { close() }.buttonStyle(PrimaryButtonStyle())
                    }
                    .padding(40)
                }
            }
            .paperBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(lang.t("关闭", "Close")) { close() } }
            }
        }
    }

    private func close() {
        StudyService.addStudyTime(ctx, seconds: Int(Date.now.timeIntervalSince(started)))
        dismiss()
    }
}
