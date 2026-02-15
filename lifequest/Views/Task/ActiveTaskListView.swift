// MARK: - ActiveTaskListView.swift
import SwiftUI
import SwiftData

struct ActiveTaskListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ActiveTask.createdAt, order: .reverse) private var tasks: [ActiveTask]
    @Query private var userProgresses: [UserProgress]
    
    // 成就引擎状态
    @State private var achievementEngine: AchievementEngine?
    
    var userProgress: UserProgress? {
        userProgresses.first
    }
    
    var body: some View {
        NavigationStack {
            taskListView
                .navigationTitle("当前任务")
                .toolbar {
                    EditButton()
                }
                // 监听成就系统事件
                .alert("等级提升!", isPresented: Binding(
                    get: { achievementEngine?.showLevelUpAlert ?? false },
                    set: { achievementEngine?.showLevelUpAlert = $0 }
                )) {
                    Button("太棒了!", role: .cancel) { }
                } message: {
                    if let level = userProgress?.currentLevel {
                        Text("恭喜你达到了等级 \(level)！继续保持！")
                    }
                }
                .alert("解锁新勋章!", isPresented: Binding(
                    get: { achievementEngine?.showBadgeUnlockAlert ?? false },
                    set: { achievementEngine?.showBadgeUnlockAlert = $0 }
                )) {
                    Button("查看", role: .cancel) { }
                } message: {
                    if let badge = achievementEngine?.newlyUnlockedBadge {
                        Text("获得了「\(badge.name)」勋章\n\(badge.badgeDescription)")
                    }
                }
        }
        .onAppear {
            setupEngine()
        }
        .onChange(of: userProgress) { _, newValue in
            if let progress = newValue {
                if achievementEngine == nil {
                    achievementEngine = AchievementEngine(userProgress: progress)
                } else {
                    achievementEngine?.updateProgress(progress)
                }
            }
        }
    }
    
    private var taskListView: some View {
        List {
            if tasks.isEmpty {
                ContentUnavailableView("无当前任务", systemImage: "checklist", description: Text("前往塔罗屋抽取你的命运任务"))
            } else {
                ForEach(tasks) { task in
                    TaskRowView(task: task) {
                        completeTask(task)
                    }
                }
                .onDelete(perform: deleteTasks)
            }
        }
    }
    
    // MARK: - Logic
    
    private func setupEngine() {
        if let progress = userProgress, achievementEngine == nil {
            achievementEngine = AchievementEngine(userProgress: progress)
        }
    }
    
    private func completeTask(_ task: ActiveTask) {
        guard !task.isCompleted else { return }
        
        // 1. 标记完成
        task.isCompleted = true
        task.completedAt = Date()
        
        // 捕捉完成时的环境信息
        let context = ContextMonitor.shared.currentContext
        task.completedLocation = context.city
        task.completedWeather = context.weatherCondition.rawValue
        
        // 2. 授予 XP & 3. 写入 XPTransaction
        // AchievementEngine 已经处理了 UserProgress 更新、检查升级、解锁勋章、写入 Transaction
        if let engine = achievementEngine {
            engine.grantXP(amount: task.xpReward, source: "完成任务: \(task.title)")
        } else {
            // Fallback if engine not ready (shouldn't happen if progress exists)
            print("Error: AchievementEngine not initialized")
        }
        
        // 4. 检查等级提升 & 5. 检查称号解锁
        // 这些逻辑也已经封装在 AchievementEngine.grantXP -> checkLevelUp 流程中
        // 以及 TitleEngine 应该监听 UserProgress 变化或被显式调用
        // 这里假设 AchievementEngine 负责主要的升级检查
        
        // 3. SwiftData 自动保存 (或显式保存)
        // try? modelContext.save()
    }
    
    private func deleteTasks(offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(tasks[index])
        }
    }
}

// MARK: - TaskRowView

struct TaskRowView: View {
    let task: ActiveTask
    let onComplete: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline)
                    .strikethrough(task.isCompleted, color: .secondary)
                    .foregroundStyle(task.isCompleted ? .secondary : .primary)
                
                Text(task.taskDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                
                HStack {
                    Label("\(task.xpReward) XP", systemImage: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                    
                    Text(task.createdAt.formatted(date: .numeric, time: .omitted))
                        .font(.caption2)
                        .foregroundStyle(.gray)
                }
                .padding(.top, 4)
            }
            
            Spacer()
            
            if task.isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.title2)
            } else {
                Button(action: onComplete) {
                    Text("完成")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle()) // 防止点击整行
            }
        }
        .padding(.vertical, 4)
        .opacity(task.isCompleted ? 0.6 : 1.0)
    }
}

#Preview {
    ActiveTaskListView()
        .modelContainer(for: [ActiveTask.self, UserProgress.self, AchievementBadge.self, XPTransaction.self], inMemory: true)
}
