import SwiftUI

/// 田字格 practice cell: a square with dashed centre lines.
struct WritingGrid: View {
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.vermilion.opacity(0.55), lineWidth: 1.5)
                Path { p in
                    p.move(to: CGPoint(x: s / 2, y: 0)); p.addLine(to: CGPoint(x: s / 2, y: s))
                    p.move(to: CGPoint(x: 0, y: s / 2)); p.addLine(to: CGPoint(x: s, y: s / 2))
                }
                .stroke(Theme.vermilion.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
            }
            .frame(width: s, height: s)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// One reference stroke as a SwiftUI shape (points are 0...1).
struct StrokeShape: Shape {
    var points: [[Double]]
    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard let first = points.first, first.count == 2 else { return p }
        p.move(to: CGPoint(x: rect.minX + first[0] * rect.width, y: rect.minY + first[1] * rect.height))
        for pt in points.dropFirst() where pt.count == 2 {
            p.addLine(to: CGPoint(x: rect.minX + pt[0] * rect.width, y: rect.minY + pt[1] * rect.height))
        }
        return p
    }
}

/// Static model character drawn from stroke data, with optional stroke numbers and highlighted stroke.
struct ModelCharacterView: View {
    var strokes: StrokeSet
    var color: Color = .primary
    var lineWidth: CGFloat = 6
    var showNumbers = false
    var highlight: Int? = nil

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack(alignment: .topLeading) {
                ForEach(strokes.indices, id: \.self) { i in
                    StrokeShape(points: strokes[i])
                        .stroke(highlight == i ? Theme.vermilion : color,
                                style: StrokeStyle(lineWidth: highlight == i ? lineWidth * 1.3 : lineWidth, lineCap: .round, lineJoin: .round))
                }
                if showNumbers {
                    ForEach(strokes.indices, id: \.self) { i in
                        if let first = strokes[i].first, first.count == 2 {
                            Text("\(i + 1)")
                                .font(.system(size: max(10, s * 0.06), weight: .bold))
                                .foregroundStyle(Theme.vermilion)
                                .position(x: first[0] * s - s * 0.03, y: first[1] * s - s * 0.03)
                        }
                    }
                }
            }
            .frame(width: s, height: s)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// Animates the strokes one after another in the correct order.
struct StrokeOrderAnimation: View {
    var strokes: StrokeSet
    var lineWidth: CGFloat = 7
    @State private var drawn = 0
    @State private var progress: CGFloat = 0
    @State private var runID = 0

    var body: some View {
        ZStack {
            WritingGrid()
            ModelCharacterView(strokes: strokes, color: .secondary.opacity(0.18), lineWidth: lineWidth)
            ForEach(strokes.indices, id: \.self) { i in
                StrokeShape(points: strokes[i])
                    .trim(from: 0, to: i < drawn ? 1 : (i == drawn ? progress : 0))
                    .stroke(i == drawn ? Theme.vermilion : Color.primary,
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(Rectangle())
        .onTapGesture { runID += 1 }
        .task(id: runID) { await play() }
        .onChange(of: strokes) { runID += 1 }
    }

    private func play() async {
        drawn = 0
        progress = 0
        try? await Task.sleep(for: .milliseconds(300))
        for i in strokes.indices {
            if Task.isCancelled { return }
            drawn = i
            progress = 0
            withAnimation(.easeInOut(duration: 0.55)) { progress = 1 }
            try? await Task.sleep(for: .milliseconds(700))
        }
        drawn = strokes.count
    }
}
