// MARK: - lifequestApp.swift
import SwiftUI
import SwiftData

@main
struct LifeQuestApp: App {
    // 初始化 SwiftData ModelContainer
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
        ])
        
        // 使用自定义配置名称 "LifeQuest_v2" 以强制创建新数据库，避免开发过程中的 Schema 冲突
        // 在正式发布时应使用正确的 SchemaMigrationPlan
        let modelConfiguration = ModelConfiguration("LifeQuest_v2", schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("无法创建 ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
