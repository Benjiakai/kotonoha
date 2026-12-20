import SwiftUI
import PencilKit

enum WritingMode: String, CaseIterable, Identifiable {
    case trace, copy, recall
    var id: String { rawValue }
    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .trace: return lang.t("描红", "Trace")
        case .copy: return lang.t("临摹", "Copy")
        case .recall: return lang.t("默写", "Recall")
        }
    }
}

/// A character to write: kana or kanji.
struct WritableItem: Identifiable, Hashable {
    var id: String
    var char: String
    var strokes: StrokeSet
    var kind: ItemKind

    init(kana: KanaItem) { id = kana.id; char = kana.char; strokes = kana.strokes; kind = .kana }
    init(kanji: KanjiItem) { id = kanji.id; char = kanji.char; strokes = kanji.strokes; kind = .kanji }
}

/// Square 田字格 cell with an Apple Pencil canvas, optional faded model underneath,
/// and an answer overlay after checking.
struct WritingPad: View {
    var strokes: StrokeSet
    var showModel: Bool
    var reveal: Bool
    var highlightStroke: Int?
    let controller: InkController

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Theme.card
                WritingGrid()
                if showModel {
                    ModelCharacterView(strokes: strokes, color: Color.secondary.opacity(0.22), lineWidth: s * 0.05)
                        .allowsHitTesting(false)
                }
                InkCanvasView(controller: controller)
                if reveal {
                    ModelCharacterView(strokes: strokes, color: Theme.matcha.opacity(0.6), lineWidth: s * 0.025,
                                       showNumbers: true, highlight: highlightStroke)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: s, height: s)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// Lined pad for writing short answers (a particle, a word, a conjugated form).
struct AnswerPad: View {
    let controller: InkController
    var height: CGFloat = 150

    var body: some View {
        ZStack {
            Theme.card
            GeometryReader { geo in
                Path { p in
                    let y = geo.size.height * 0.78
                    p.move(to: CGPoint(x: 16, y: y)); p.addLine(to: CGPoint(x: geo.size.width - 16, y: y))
                }
                .stroke(Theme.rule, style: StrokeStyle(lineWidth: 1.2, dash: [6, 6]))
            }
            InkCanvasView(controller: controller)
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.rule))
    }
}
