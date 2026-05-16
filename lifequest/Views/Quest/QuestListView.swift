// MARK: - QuestListView.swift
import SwiftUI
import SwiftData

struct QuestListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<ActiveTask> { task in
        task.isCompleted == false && task.sourceTarotTaskID == nil // 仅显示 Context 生成的任务，或者所有未完成任务
        // 这里假设 Context 生成的任务 sourceTarotTaskID 为 nil
        // 实际可能需要更精确的过滤，例如 createdAt 是今天
    }, sort: \ActiveTask.createdAt, order: .reverse)
    private var dailyQuests: [ActiveTask]
    
    @Query private var userProgresses: [UserProgress]
    
    // 引擎
    @State private var contextEngine: ContextQuestEngine?
    @State private var achievementEngine: AchievementEngine?
    
    // UI 状态
    @State private var isRefreshing = false
    
    var userProgress: UserProgress? {
        userProgresses.first
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if dailyQuests.isEmpty {
                        ContentUnavailableView {
                            Label("今日探索", systemImage: "map")
                        } description: {
                            Text("下拉刷新，根据当前环境生成适合你的任务。")
                        }
                        .frame(minHeight: 300)
                    } else {
                        ForEach(dailyQuests) { task in
                            QuestCardView(task: task) {
                                completeTask(task)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("每日探索")
            .refreshable {
                await refreshQuests()
            }
            .onAppear {
                initializeEngines()
            }
        }
    }
    
    // MARK: - Logic
    
    private func initializeEngines() {
        if contextEngine == nil {
            contextEngine = ContextQuestEngine(modelContext: modelContext)
        }
        if let progress = userProgress, achievementEngine == nil {
            achievementEngine = AchievementEngine(userProgress: progress)
        }
    }
    
    private func refreshQuests() async {
        guard let engine = contextEngine else { return }
        isRefreshing = true
        
        // 1. 获取真实环境上下文 (从 ContextMonitor)
        let context = ContextMonitor.shared.currentContext
        
        // 2. 生成任务 (Engine 内部会处理写入 SwiftData)
        engine.generateDailyQuests(context: context)
        
        // 3. 模拟延迟让 UI 更自然
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        isRefreshing = false
    }
    
    private func completeTask(_ task: ActiveTask) {
        guard !task.isCompleted else { return }
        
        // 动画和状态更新
        withAnimation {
            task.isCompleted = true
            task.completedAt = Date()
            
            // 捕捉完成时的环境信息
            let context = ContextMonitor.shared.currentContext
            task.completedLocation = context.city
            task.completedWeather = context.weatherCondition.rawValue
        }
        
        // 奖励结算
        if let engine = achievementEngine {
            engine.grantXP(amount: task.xpReward, source: "每日探索: \(task.title)")
        }
    }
}

// MARK: - QuestCardView

struct QuestCardView: View {
    let task: ActiveTask
    let onComplete: () -> Void
    
    // 解析图标
    var iconName: String {
        if let raw = task.categoryRaw, let cat = QuestCategory(rawValue: raw) {
            return cat.iconName
        }
        return "star.circle.fill"
    }
    
    var categoryColor: Color {
        if let raw = task.categoryRaw, let cat = QuestCategory(rawValue: raw) {
            switch cat {
            case .outdoor: return .green
            case .culture: return .orange
            case .social: return .blue
            case .introspective: return .purple
            case .nightlife: return .indigo
            }
        }
        return .gray
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // 图标区域
            ZStack {
                Circle()
                    .fill(categoryColor.opacity(0.1))
                    .frame(width: 50, height: 50)
                
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundStyle(categoryColor)
            }
            
            // 文本区域
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .strikethrough(task.isCompleted)
                
                Text(task.taskDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                
                HStack {
                    Label("\(task.xpReward) XP", systemImage: "sparkles")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                        .fontWeight(.bold)
                }
            }
            
            Spacer()
            
            // 按钮区域
            if !task.isCompleted {
                Button(action: onComplete) {
                    Image(systemName: "checkmark")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                        )
                        .shadow(color: .blue.opacity(0.3), radius: 4, y: 2)
                }
                .buttonStyle(ScaleButtonStyle())
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.green)
                    .transition(.scale)
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        .opacity(task.isCompleted ? 0.6 : 1.0)
    }
}

#Preview {
    QuestListView()
        .modelContainer(for: [ActiveTask.self, UserProgress.self, AchievementBadge.self, XPTransaction.self], inMemory: true)
}
