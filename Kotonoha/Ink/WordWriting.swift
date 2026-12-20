import SwiftUI
import PencilKit
import Observation

/// Holds one Pencil canvas per character of a word and checks them all at once.
@MainActor
@Observable
final class WordInk {
    struct Cell: Identifiable {
        let id: Int
        let char: String
        let strokes: StrokeSet?          // nil = not written (e.g. "～"); shown as printed text
        let controller: InkController
    }

    private(set) var cells: [Cell] = []
    private(set) var results: [Int: StrokeCheckResult] = [:]
    private(set) var word = ""
    var erasing = false {
        didSet { for c in cells { c.controller.tool = erasing ? .eraser : .pen } }
    }
    @ObservationIgnored private var editOrder: [Int] = []

    func configure(word: String, store: ContentStore, pencilOnly: Bool) {
        guard word != self.word || cells.isEmpty else { clear(); return }
        self.word = word
        results = [:]
        editOrder = []
        erasing = false
        cells = Array(word).enumerated().map { i, ch in
            let c = String(ch)
            let controller = InkController(pencilOnly: pencilOnly, penWidth: 7)
            let cell = Cell(id: i, char: c, strokes: store.strokes(for: c), controller: controller)
            controller.onDrawingChange = { [weak self] _ in self?.didEdit(i) }
            return cell
        }
    }

    private func didEdit(_ i: Int) {
        editOrder.append(i)
        results[i] = nil
    }

    var writableCells: [Cell] { cells.filter { $0.strokes != nil } }
    var hasInk: Bool { cells.contains { $0.controller.strokeCount > 0 } }
    var isChecked: Bool { !results.isEmpty }
    var allCorrect: Bool { !writableCells.isEmpty && writableCells.allSatisfy { results[$0.id]?.isCorrect == true } }
    var score: Double {
        let w = writableCells
        guard !w.isEmpty else { return 0 }
        return w.map { results[$0.id]?.score ?? 0 }.reduce(0, +) / Double(w.count)
    }

    @discardableResult
    func check() -> Bool {
        var r: [Int: StrokeCheckResult] = [:]
        for c in writableCells {
            r[c.id] = StrokeChecker.check(drawing: c.controller.drawing, box: c.controller.canvasBounds, reference: c.strokes ?? [])
        }
        results = r
        return allCorrect
    }

    func result(_ id: Int) -> StrokeCheckResult? { results[id] }

    func undo() {
        while let i = editOrder.popLast() {
            let c = cells[i].controller
            if c.canUndo { c.undo(); editOrder.removeLast(); return }   // undo() re-records the edit; drop it
        }
    }

    func clear() {
        for c in cells { c.controller.clear() }
        results = [:]
        editOrder = []
    }

    /// Short summary like "第2个字：第3画方向反了。"
    func message(_ lang: AppLanguage) -> String? {
        guard isChecked else { return nil }
        if allCorrect { return lang.t("整个单词都写对了！", "The whole word is correct!") }
        for c in writableCells {
            if let r = results[c.id], !r.isCorrect {
                return lang.t("第 \(c.id + 1) 个字「\(c.char)」：", "Character \(c.id + 1) 「\(c.char)」: ") + r.message(lang)
            }
        }
        return nil
    }
}

/// A row of 田字格 cells, one per character of the word.
struct WordWritingView: View {
    let ink: WordInk
    var showModel: Bool
    var reveal: Bool
    var maxCell: CGFloat = 200

    var body: some View {
        GeometryReader { geo in
            let n = CGFloat(max(ink.cells.count, 1))
            let side = min(maxCell, (geo.size.width - (n - 1) * 8) / n)
            HStack(spacing: 8) {
                ForEach(ink.cells) { cell in
                    VStack(spacing: 4) {
                        if let strokes = cell.strokes {
                            WritingPad(strokes: strokes, showModel: showModel,
                                       reveal: reveal || ink.result(cell.id) != nil,
                                       highlightStroke: ink.result(cell.id)?.firstBadStroke, controller: cell.controller)
                                .frame(width: side, height: side)
                        } else {
                            Text(cell.char)
                                .font(Theme.mincho(side * 0.6))
                                .frame(width: side, height: side)
                                .background(Theme.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
                        }
                        Group {
                            if let r = ink.result(cell.id) {
                                Image(systemName: r.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(r.isCorrect ? Theme.matcha : Theme.vermilion)
                            } else {
                                Image(systemName: "circle").opacity(0)
                            }
                        }
                        .font(.title3)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: min(maxCell, 200) + 32)
    }
}

/// Pen / eraser / undo / clear for a whole word.
struct WordToolBar: View {
    @Bindable var ink: WordInk
    @Environment(\.appLanguage) private var lang

    var body: some View {
        HStack(spacing: 6) {
            Button { ink.erasing = false } label: {
                Image(systemName: "pencil.tip").frame(width: 40, height: 40)
                    .background(!ink.erasing ? Theme.vermilion.opacity(0.18) : .clear, in: Circle())
            }
            Button { ink.erasing = true } label: {
                Image(systemName: "eraser").frame(width: 40, height: 40)
                    .background(ink.erasing ? Theme.vermilion.opacity(0.18) : .clear, in: Circle())
            }
            Divider().frame(height: 24)
            Button { ink.undo() } label: { Image(systemName: "arrow.uturn.backward").frame(width: 40, height: 40) }
                .disabled(!ink.hasInk)
            Button(role: .destructive) { ink.clear() } label: { Image(systemName: "trash").frame(width: 40, height: 40) }
                .disabled(!ink.hasInk)
        }
        .font(.title3)
        .padding(6)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.rule))
    }
}
