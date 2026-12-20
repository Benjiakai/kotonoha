import SwiftUI
import UIKit

/// Calm Japanese stationery look: washi paper, sumi ink, a vermilion hanko accent.
enum Theme {
    static let paper = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(red: 0.11, green: 0.105, blue: 0.10, alpha: 1)
                                      : UIColor(red: 0.973, green: 0.957, blue: 0.925, alpha: 1)
    })
    static let card = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(red: 0.16, green: 0.155, blue: 0.15, alpha: 1)
                                      : UIColor(red: 1.0, green: 0.995, blue: 0.985, alpha: 1)
    })
    static let rule = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.12) : UIColor(red: 0.45, green: 0.38, blue: 0.30, alpha: 0.18)
    })
    static let vermilion = Color.accentColor
    static let indigo = Color(red: 0.20, green: 0.33, blue: 0.52)
    static let matcha = Color(red: 0.42, green: 0.56, blue: 0.30)
    static let gold = Color(red: 0.78, green: 0.60, blue: 0.22)

    static func color(for kind: ItemKind) -> Color {
        switch kind {
        case .kana: return indigo
        case .kanji: return vermilion
        case .vocab: return matcha
        case .grammar: return gold
        case .exercise, .passageQuestion: return .purple
        }
    }

    /// Mincho font for big Japanese characters (falls back to the system serif).
    static func mincho(_ size: CGFloat) -> Font {
        UIFont(name: "HiraMinProN-W3", size: size) != nil ? .custom("HiraMinProN-W3", size: size) : .system(size: size, design: .serif)
    }
    static func minchoBold(_ size: CGFloat) -> Font {
        UIFont(name: "HiraMinProN-W6", size: size) != nil ? .custom("HiraMinProN-W6", size: size) : .system(size: size, weight: .semibold, design: .serif)
    }
}

struct PaperCard: ViewModifier {
    var padding: CGFloat = 20
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.rule, lineWidth: 1))
    }
}

extension View {
    func paperCard(padding: CGFloat = 20) -> some View { modifier(PaperCard(padding: padding)) }
    func paperBackground() -> some View { background(Theme.paper.ignoresSafeArea()) }
}

struct SectionTitle: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.system(.title3, design: .serif).weight(.semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A small coloured label such as "N5" or "汉字".
struct Badge: View {
    var text: String
    var color: Color = Theme.vermilion
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(color.opacity(0.14), in: Capsule())
            .foregroundStyle(color)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.horizontal, 20).padding(.vertical, 12)
            .frame(minHeight: 48)
            .background(Theme.vermilion.opacity(configuration.isPressed ? 0.75 : 1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(.white)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .frame(minHeight: 48)
            .background(Theme.card.opacity(configuration.isPressed ? 0.6 : 1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.rule, lineWidth: 1))
    }
}
