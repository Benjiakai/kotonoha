import SwiftUI
import PencilKit
import Observation

enum InkTool: String, CaseIterable, Identifiable {
    case pen, marker, eraser, lasso
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .pen: return "pencil.tip"
        case .marker: return "highlighter"
        case .eraser: return "eraser"
        case .lasso: return "lasso"
        }
    }
}

/// Owns one PKCanvasView and exposes on-screen controls (works with every Apple Pencil model).
@MainActor
@Observable
final class InkController {
    var tool: InkTool = .pen { didSet { apply() } }
    var penWidth: CGFloat = 7 { didSet { apply() } }
    var pencilOnly: Bool = true { didSet { apply() } }
    var markerColor: UIColor = UIColor(red: 1.0, green: 0.82, blue: 0.2, alpha: 1)
    private(set) var strokeCount: Int = 0
    private(set) var canUndo = false
    private(set) var canRedo = false

    @ObservationIgnored private weak var canvas: PKCanvasView?
    @ObservationIgnored private var redoStack: [PKStroke] = []
    @ObservationIgnored private var changingProgrammatically = false
    @ObservationIgnored var onDrawingChange: ((PKDrawing) -> Void)?

    init(pencilOnly: Bool = true, penWidth: CGFloat = 7) {
        self.pencilOnly = pencilOnly
        self.penWidth = penWidth
    }

    func attach(_ c: PKCanvasView) {
        canvas = c
        apply()
        refresh()
    }

    private func apply() {
        guard let c = canvas else { return }
        c.drawingPolicy = pencilOnly ? .pencilOnly : .anyInput
        switch tool {
        case .pen: c.tool = PKInkingTool(.pen, color: .black, width: penWidth)
        case .marker: c.tool = PKInkingTool(.marker, color: markerColor, width: 22)
        case .eraser: c.tool = PKEraserTool(.vector)
        case .lasso: c.tool = PKLassoTool()
        }
    }

    /// The canvas's own bounds, used as the writing box for stroke checking.
    var canvasBounds: CGRect { canvas?.bounds ?? .zero }

    var drawing: PKDrawing {
        get { canvas?.drawing ?? PKDrawing() }
        set { setDrawing(newValue) }
    }

    func setDrawing(_ d: PKDrawing) {
        changingProgrammatically = true
        canvas?.drawing = d
        changingProgrammatically = false
        redoStack.removeAll()
        refresh()
    }

    func undo() {
        guard let c = canvas, !c.drawing.strokes.isEmpty else { return }
        var d = c.drawing
        let last = d.strokes.removeLast()
        redoStack.append(last)
        changingProgrammatically = true
        c.drawing = d
        changingProgrammatically = false
        refresh()
        onDrawingChange?(d)
    }

    func redo() {
        guard let c = canvas, let s = redoStack.popLast() else { return }
        var d = c.drawing
        d.strokes.append(s)
        changingProgrammatically = true
        c.drawing = d
        changingProgrammatically = false
        refresh()
        onDrawingChange?(d)
    }

    func clear() {
        guard let c = canvas else { return }
        changingProgrammatically = true
        c.drawing = PKDrawing()
        changingProgrammatically = false
        redoStack.removeAll()
        refresh()
        onDrawingChange?(c.drawing)
    }

    fileprivate func userDidDraw(_ d: PKDrawing) {
        guard !changingProgrammatically else { return }
        redoStack.removeAll()
        refresh()
        onDrawingChange?(d)
    }

    private func refresh() {
        strokeCount = canvas?.drawing.strokes.count ?? 0
        canUndo = strokeCount > 0
        canRedo = !redoStack.isEmpty
    }
}

/// SwiftUI wrapper around PKCanvasView with a transparent background.
struct InkCanvasView: UIViewRepresentable {
    let controller: InkController
    var initialDrawing: PKDrawing? = nil

    func makeCoordinator() -> Coordinator { Coordinator(controller: controller) }

    func makeUIView(context: Context) -> PKCanvasView {
        let c = PKCanvasView()
        c.backgroundColor = .clear
        c.isOpaque = false
        c.isScrollEnabled = false
        c.contentInsetAdjustmentBehavior = .never
        if let d = initialDrawing { c.drawing = d }
        c.delegate = context.coordinator
        controller.attach(c)
        return c
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, PKCanvasViewDelegate {
        let controller: InkController
        init(controller: InkController) { self.controller = controller }
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            controller.userDidDraw(canvasView.drawing)
        }
    }
}

/// Floating capsule of tool buttons. Every action is on screen, no Pencil gestures required.
struct ToolPalette: View {
    @Bindable var controller: InkController
    var tools: [InkTool] = [.pen, .eraser]
    var axis: Axis = .horizontal
    @Environment(\.appLanguage) private var lang

    var body: some View {
        let layout = axis == .horizontal ? AnyLayout(HStackLayout(spacing: 6)) : AnyLayout(VStackLayout(spacing: 6))
        layout {
            ForEach(tools) { t in
                Button { controller.tool = t } label: {
                    Image(systemName: t.symbol)
                        .frame(width: 40, height: 40)
                        .background(controller.tool == t ? Theme.vermilion.opacity(0.18) : .clear, in: Circle())
                }
                .accessibilityLabel(t.rawValue)
            }
            Divider().frame(width: axis == .horizontal ? nil : 24, height: axis == .horizontal ? 24 : nil)
            Button { controller.undo() } label: { Image(systemName: "arrow.uturn.backward").frame(width: 40, height: 40) }
                .disabled(!controller.canUndo)
            Button { controller.redo() } label: { Image(systemName: "arrow.uturn.forward").frame(width: 40, height: 40) }
                .disabled(!controller.canRedo)
            Button(role: .destructive) { controller.clear() } label: { Image(systemName: "trash").frame(width: 40, height: 40) }
                .disabled(!controller.canUndo)
            Button { controller.pencilOnly.toggle() } label: {
                Image(systemName: controller.pencilOnly ? "applepencil" : "hand.draw")
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel(lang.t("切换手指书写", "Toggle finger drawing"))
        }
        .font(.title3)
        .padding(6)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.rule))
    }
}
