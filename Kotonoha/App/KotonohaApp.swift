import SwiftUI
import SwiftData

@main
struct KotonohaApp: App {
    @State private var store = ContentStore()
    @AppStorage(SettingsKey.language) private var languageRaw = AppLanguage.zh.rawValue

    private let container: ModelContainer = {
        let schema = Schema(AppSchema.models)
        do {
            return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema)])
        } catch {
            fatalError("Could not open the study database: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(\.appLanguage, AppLanguage(rawValue: languageRaw) ?? .zh)
        }
        .modelContainer(container)
    }
}
