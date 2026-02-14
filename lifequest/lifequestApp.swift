// MARK: - lifequestApp.swift
import SwiftUI
import SwiftData

@main
struct LifeQuestApp: App {
    // 初始化 SwiftData ModelContainer
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            ActiveTask.self,
            UserProgress.self,
            AchievementBadge.self,
            XPTransaction.self,
            PlayerTitle.self,
            TitleHistoryRecord.self,
            MilestoneRecord.self,
            LifeStoryRecord.self
        ])
        
        // 使用自定义配置名称 "LifeQuest_v3" 以强制创建新数据库，避免开发过程中的 Schema 冲突
        // 在正式发布时应使用正确的 SchemaMigrationPlan
        let modelConfiguration = ModelConfiguration("LifeQuest_v3", schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("无法创建 ModelContainer: \(error)")
        }
    }()

    // 使用 State 保持 AppFlowController 的生命周期
    // 注意：AppFlowController 需要 ModelContext，但在这里我们还无法直接从 Environment 获取
    // 因此我们将在 RootView 的包装层中创建它，或者延迟初始化
    // 更好的方式是让 RootView 负责 FlowController 的注入，或者在 App 层手动创建
    // 鉴于 SwiftData 的 ModelContainer 在这里初始化，我们可以手动创建 FlowController
    
    @State private var flowController: AppFlowController?

    var body: some Scene {
        WindowGroup {
            // 使用 Group 包裹以处理 flowController 的可选性
            Group {
                if let controller = flowController {
                    RootView()
                        .environment(controller)
                } else {
                    // 临时的启动画面，直到 FlowController 初始化完成
                    Color.black.ignoresSafeArea()
                        .onAppear {
                            // 在 View 出现时初始化 FlowController
                            // 注意：我们需要确保 ModelContainer 已经就绪
                            let context = sharedModelContainer.mainContext
                            flowController = AppFlowController(modelContext: context)
                        }
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
