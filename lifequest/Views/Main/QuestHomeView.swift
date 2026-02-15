// MARK: - QuestHomeView.swift
import SwiftUI
import SwiftData

struct QuestHomeView: View {
    // MARK: - Dependencies
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<ActiveTask> { task in
            // 显示未完成的任务，或者今天完成的任务
            true 
        },
        sort: \ActiveTask.createdAt,
        order: .reverse
    ) private var tasks: [ActiveTask]
    @Query private var userProgressList: [UserProgress]
    
    // MARK: - State
    @State private var isRefreshing = false
    @State private var floatingXPs: [FloatingXP] = []
    @State private var screenSize: CGSize = .zero

    // MARK: - Body
    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ZStack {
                    // 背景
                    AppTheme.Colors.background.ignoresSafeArea()
                    
                    VStack(spacing: 0) {
                        // Header
                        HStack {
                            Text("Today")
                                .font(AppTheme.Typography.display(size: 34))
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                            Spacer()
                        }
                        .padding(.horizontal, AppTheme.Style.padding)
                        .padding(.top, 20)
                        .padding(.bottom, 10)
                        
                        if tasks.isEmpty {
                            ContentUnavailableView {
                                Label("No Active Quests", systemImage: "clipboard")
                            } description: {
                                Text("Pull to refresh to generate new quests.")
                            }
                        } else {
                            ScrollView {
                                LazyVStack(spacing: 0) { // 去除间距，打造极简列表感
                                    ForEach(tasks) { task in
                                        QuestCard(task: task) {
                                            completeTask(task)
                                        }
                                        .padding(.horizontal, AppTheme.Style.padding)
                                        .padding(.vertical, 12)
                                        .background(
                                            // 分割线
                                            VStack {
                                                Spacer()
                                                Divider()
                                                    .padding(.leading, AppTheme.Style.padding + 40) // 对齐文本
                                            }
                                        )
                                        .transition(.opacity) // 淡出效果
                                    }
                                }
                                .padding(.bottom, 20)
                            }
                            .refreshable {
                                await refreshQuests()
                            }
                        }
                    }
                    
                    // XP 飘字层 (极简风格：仅显示数字，无复杂特效)
                    ForEach(floatingXPs) { item in
                        Text("+\(item.amount)")
                            .font(AppTheme.Typography.header())
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                            .position(item.position)
                            .opacity(item.opacity)
                            .zIndex(100)
                    }
                }
                .onAppear {
                    screenSize = geometry.size
                }
                .onChange(of: geometry.size) { _, newSize in
                    screenSize = newSize
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }
    
    // MARK: - Actions
    
    private func completeTask(_ task: ActiveTask) {
        guard !task.isCompleted else { return }
        
        withAnimation(.spring) {
            task.isCompleted = true
            task.completedAt = Date()
            
            // 捕捉完成时的环境信息
            let context = ContextMonitor.shared.currentContext
            task.completedLocation = context.city
            task.completedWeather = context.weatherCondition.rawValue
        }
        
        // 触发震动
        let generator = UIImpactFeedbackGenerator(style: .light) // 更轻的震动
        generator.impactOccurred()
        
        // 显示 XP 飘字
        showFloatingXP(amount: task.xpReward)
        
        // 实际逻辑：调用 AchievementEngine
        grantXP(amount: task.xpReward, source: task.title)
    }
    
    private func grantXP(amount: Int, source: String) {
        guard let progress = userProgressList.first else { return }
        
        let engine = AchievementEngine(userProgress: progress)
        engine.grantXP(amount: amount, source: source)
        
        try? modelContext.save()
    }
    
    private func showFloatingXP(amount: Int) {
        let id = UUID()
        let startPos = CGPoint(x: screenSize.width / 2, y: screenSize.height / 2)
        
        let item = FloatingXP(id: id, amount: amount, position: startPos, opacity: 1.0)
        floatingXPs.append(item)
        
        withAnimation(.easeOut(duration: 1.0)) {
            if let index = floatingXPs.firstIndex(where: { $0.id == id }) {
                floatingXPs[index].position.y -= 50
                floatingXPs[index].opacity = 0
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            floatingXPs.removeAll(where: { $0.id == id })
        }
    }
    
    private func refreshQuests() async {
        isRefreshing = true
        let engine = ContextQuestEngine(modelContext: modelContext)
        let context = ContextSnapshot(
             date: Date(),
             isRaining: false,
             isNight: false,
             locationType: .residential
         )
         engine.generateDailyQuests(context: context)
         isRefreshing = false
    }
}

// MARK: - Models & Subviews

struct FloatingXP: Identifiable {
    let id: UUID
    let amount: Int
    var position: CGPoint
    var opacity: Double
}

struct QuestCard: View {
    let task: ActiveTask
    let onComplete: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 左侧状态指示 (细边框圆圈)
            Button(action: onComplete) {
                Circle()
                    .strokeBorder(
                        task.isCompleted ? AppTheme.Colors.textTertiary : AppTheme.Colors.textPrimary,
                        lineWidth: 1 // 极细边框
                    )
                    .background(
                        Circle()
                            .fill(task.isCompleted ? AppTheme.Colors.textTertiary : Color.clear)
                    )
                    .frame(width: 20, height: 20)
                    .overlay {
                        if task.isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(AppTheme.Colors.surface)
                        }
                    }
            }
            .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 4) {
                // 标题
                Text(task.title)
                    .font(AppTheme.Typography.body(size: 17))
                    .foregroundStyle(task.isCompleted ? AppTheme.Colors.textTertiary : AppTheme.Colors.textPrimary)
                    .strikethrough(task.isCompleted)
                
                // 描述
                if !task.taskDescription.isEmpty {
                    Text(task.taskDescription)
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            // XP (极简，右侧显示)
            Text("\(task.xpReward)")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textTertiary)
                .opacity(task.isCompleted ? 0.5 : 1.0)
        }
        .contentShape(Rectangle()) // 扩大点击区域
        .onTapGesture {
            onComplete()
        }
        .opacity(task.isCompleted ? 0.5 : 1.0) // 整体淡出
    }
}
