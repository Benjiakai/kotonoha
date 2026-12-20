import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case zh, en
    var id: String { rawValue }
    var displayName: String { self == .zh ? "简体中文" : "English" }

    func t(_ zh: String, _ en: String) -> String { self == .zh ? zh : en }
    func t(_ text: LocalizedText) -> String {
        if self == .zh { return text.zh.isEmpty ? text.en : text.zh }
        return text.en.isEmpty ? text.zh : text.en
    }
}

private struct AppLanguageKey: EnvironmentKey {
    static let defaultValue: AppLanguage = .zh
}

extension EnvironmentValues {
    var appLanguage: AppLanguage {
        get { self[AppLanguageKey.self] }
        set { self[AppLanguageKey.self] = newValue }
    }
}

enum SettingsKey {
    static let language = "uiLanguage"
    static let leftHanded = "leftHanded"
    static let pencilOnly = "pencilOnly"
    static let showFurigana = "showFurigana"
    static let readerFontSize = "readerFontSize"
    static let vocabWritingCards = "vocabWritingCards"
    /// true once the user has chosen their exam and weekly schedule (first-launch setup).
    static let planConfigured = "planConfigured"
    /// Bumped every time the plan is saved, so screens that show it can refresh.
    static let planRevision = "planRevision"
}
