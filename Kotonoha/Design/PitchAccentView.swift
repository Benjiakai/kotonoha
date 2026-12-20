import SwiftUI

enum Mora {
    private static let small: Set<Character> = ["ゃ", "ゅ", "ょ", "ぁ", "ぃ", "ぅ", "ぇ", "ぉ", "ャ", "ュ", "ョ", "ァ", "ィ", "ゥ", "ェ", "ォ"]

    /// Splits a kana reading into morae (きょう → きょ・う).
    static func split(_ reading: String) -> [String] {
        var result: [String] = []
        for ch in reading {
            if small.contains(ch), let last = result.popLast() {
                result.append(last + String(ch))
            } else {
                result.append(String(ch))
            }
        }
        return result
    }
}

/// Draws a Tokyo-style pitch accent line over the reading. The last hollow dot is the following particle.
struct PitchAccentView: View {
    var reading: String
    var accent: Int
    private let step: CGFloat = 24

    private var morae: [String] { Mora.split(reading) }
    private var highs: [Bool] {
        (0...morae.count).map { i in
            if accent == 0 { return i != 0 }
            if accent == 1 { return i == 0 }
            return i != 0 && i < accent
        }
    }

    var body: some View {
        let count = morae.count + 1
        VStack(spacing: 2) {
            Canvas { ctx, size in
                let pts = (0..<count).map { i in
                    CGPoint(x: CGFloat(i) * step + step / 2, y: highs[i] ? 6 : size.height - 6)
                }
                var line = Path()
                line.addLines(pts)
                ctx.stroke(line, with: .color(Theme.vermilion), lineWidth: 1.5)
                for (i, p) in pts.enumerated() {
                    let r = CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7)
                    if i == count - 1 {
                        ctx.stroke(Path(ellipseIn: r), with: .color(Theme.vermilion), lineWidth: 1.2)
                    } else {
                        ctx.fill(Path(ellipseIn: r), with: .color(Theme.vermilion))
                    }
                }
            }
            .frame(width: CGFloat(count) * step, height: 24)
            HStack(spacing: 0) {
                ForEach(Array(morae.enumerated()), id: \.offset) { _, m in
                    Text(m).font(.callout).frame(width: step)
                }
                Text("").frame(width: step)
            }
        }
        .accessibilityLabel("pitch accent \(accent)")
    }
}

extension PitchAccentView {
    static func patternName(_ accent: Int, moraCount: Int, language: AppLanguage) -> String {
        if accent == 0 { return language.t("平板型 [0]", "Heiban [0]") }
        if accent == 1 { return language.t("头高型 [1]", "Atamadaka [1]") }
        if accent == moraCount { return language.t("尾高型 [\(accent)]", "Odaka [\(accent)]") }
        return language.t("中高型 [\(accent)]", "Nakadaka [\(accent)]")
    }
}
