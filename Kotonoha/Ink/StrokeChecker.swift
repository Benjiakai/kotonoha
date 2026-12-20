import Foundation
import CoreGraphics
import PencilKit

/// Compares handwritten strokes with reference stroke data (count, order, direction, shape).
struct StrokeCheckResult {
    enum Problem: Equatable {
        case none
        case strokeCount(expected: Int, got: Int)
        case stroke(index: Int, reason: Reason)
    }
    enum Reason: Equatable { case direction, shape, position }

    var problem: Problem
    var strokeOK: [Bool]
    var score: Double          // 0...1

    var isCorrect: Bool { problem == .none }
    var firstBadStroke: Int? {
        if case .stroke(let i, _) = problem { return i }
        return nil
    }

    func message(_ lang: AppLanguage) -> String {
        switch problem {
        case .none:
            return lang.t("笔画数、顺序和方向都正确！", "Stroke count, order and direction all correct!")
        case .strokeCount(let e, let g):
            return lang.t("笔画数不对：应为 \(e) 画，你写了 \(g) 画。", "Wrong stroke count: expected \(e), you wrote \(g).")
        case .stroke(let i, let r):
            switch r {
            case .direction: return lang.t("第 \(i + 1) 画方向反了。", "Stroke \(i + 1) goes the wrong way.")
            case .position: return lang.t("第 \(i + 1) 画位置或顺序不对。", "Stroke \(i + 1) is in the wrong place or order.")
            case .shape: return lang.t("第 \(i + 1) 画形状差别较大。", "Stroke \(i + 1) has a different shape.")
            }
        }
    }
}

enum StrokeChecker {
    static let samples = 16

    /// - Parameters:
    ///   - drawing: the user's ink
    ///   - box: the writing cell in canvas coordinates
    ///   - reference: normalised reference strokes
    static func check(drawing: PKDrawing, box: CGRect, reference: StrokeSet) -> StrokeCheckResult {
        let user: [[CGPoint]] = drawing.strokes.map { stroke in
            let pts = stroke.path.interpolatedPoints(by: .distance(3)).map { $0.location.applying(stroke.transform) }
            return pts.map { CGPoint(x: ($0.x - box.minX) / max(box.width, 1), y: ($0.y - box.minY) / max(box.height, 1)) }
        }.filter { !$0.isEmpty }

        let ref: [[CGPoint]] = reference.map { s in s.compactMap { $0.count == 2 ? CGPoint(x: $0[0], y: $0[1]) : nil } }

        guard user.count == ref.count else {
            return StrokeCheckResult(problem: .strokeCount(expected: ref.count, got: user.count),
                                     strokeOK: Array(repeating: false, count: ref.count), score: 0)
        }

        // Normalise the whole character into the reference bounding box, so small or off-centre writing still counts.
        let mappedUser = fit(user, into: bounds(ref))

        var oks: [Bool] = []
        var firstProblem: StrokeCheckResult.Problem = .none
        var total = 0.0
        for i in ref.indices {
            let u = resample(mappedUser[i], samples)
            let r = resample(ref[i], samples)
            let dist = Double(zip(u, r).map { hypot($0.x - $1.x, $0.y - $1.y) }.reduce(0, +)) / Double(samples)
            let reversed = Double(zip(u, r.reversed()).map { hypot($0.x - $1.x, $0.y - $1.y) }.reduce(0, +)) / Double(samples)
            var reason: StrokeCheckResult.Reason? = nil
            if dist > 0.16 {
                reason = reversed + 0.03 < dist && reversed < 0.16 ? .direction : (dist > 0.28 ? .position : .shape)
            }
            oks.append(reason == nil)
            total += max(0, 1 - dist / 0.3)
            if let reason, firstProblem == .none { firstProblem = .stroke(index: i, reason: reason) }
        }
        return StrokeCheckResult(problem: firstProblem, strokeOK: oks, score: total / Double(max(ref.count, 1)))
    }

    private static func bounds(_ strokes: [[CGPoint]]) -> CGRect {
        let all = strokes.flatMap { $0 }
        guard let f = all.first else { return .zero }
        var r = CGRect(origin: f, size: .zero)
        for p in all { r = r.union(CGRect(origin: p, size: .zero)) }
        return r
    }

    private static func fit(_ strokes: [[CGPoint]], into target: CGRect) -> [[CGPoint]] {
        let src = bounds(strokes)
        let srcSide = max(src.width, src.height, 0.05)
        let dstSide = max(target.width, target.height, 0.05)
        let scale = dstSide / srcSide
        return strokes.map { s in
            s.map { p in
                CGPoint(x: target.midX + (p.x - src.midX) * scale, y: target.midY + (p.y - src.midY) * scale)
            }
        }
    }

    static func resample(_ pts: [CGPoint], _ n: Int) -> [CGPoint] {
        guard pts.count > 1 else { return Array(repeating: pts.first ?? .zero, count: n) }
        var lengths: [CGFloat] = [0]
        for i in 1..<pts.count { lengths.append(lengths[i - 1] + hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)) }
        let total = lengths.last ?? 0
        guard total > 0 else { return Array(repeating: pts[0], count: n) }
        var out: [CGPoint] = []
        var j = 0
        for k in 0..<n {
            let target = total * CGFloat(k) / CGFloat(n - 1)
            while j < lengths.count - 2 && lengths[j + 1] < target { j += 1 }
            let seg = max(lengths[j + 1] - lengths[j], 0.0001)
            let t = (target - lengths[j]) / seg
            out.append(CGPoint(x: pts[j].x + (pts[j + 1].x - pts[j].x) * t, y: pts[j].y + (pts[j + 1].y - pts[j].y) * t))
        }
        return out
    }
}
