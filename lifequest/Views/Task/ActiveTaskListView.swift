// MARK: - ActiveTaskListView.swift
import SwiftUI
import SwiftData

struct ActiveTaskListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ActiveTask.createdAt, order: .reverse) private var tasks: [ActiveTask]
    @Query private var userProgresses: [UserProgress]
    
    // 成就引擎状态
    @State private var achievementEngine: AchievementEngine?
    
    // 导航状态
    @State private var selectedTaskForExecution: ActiveTask?
    @State private var selectedTaskForCompletion: ActiveTask?
    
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
                        // 点击完成按钮
                        selectedTaskForCompletion = task
                    } onTap: {
                        // 点击任务行，进入执行界面
                        if !task.isCompleted {
                            selectedTaskForExecution = task
                        }
                    }
                }
                .onDelete(perform: deleteTasks)
            }
        }
        .sheet(item: $selectedTaskForExecution) { task in
            NavigationStack {
                TaskExecutionView(task: task)
            }
        }
        .sheet(item: $selectedTaskForCompletion) { task in
            NavigationStack {
                TaskCompletionView(task: task)
            }
        }
    }
    
    // MARK: - Logic
    
    private func setupEngine() {
        if let progress = userProgress, achievementEngine == nil {
            achievementEngine = AchievementEngine(userProgress: progress)
        }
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
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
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
                        
                        // 显示执行时间
                        if task.accumulatedTime > 0 {
                            Label(formatTime(task.accumulatedTime), systemImage: "clock")
                                .font(.caption2)
                                .foregroundStyle(.blue)
                        }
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
        .buttonStyle(PlainButtonStyle())
    }
    
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let minutes = Int(timeInterval) / 60
        let seconds = Int(timeInterval) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

#Preview {
    ActiveTaskListView()
        .modelContainer(for: [ActiveTask.self, UserProgress.self, AchievementBadge.self, XPTransaction.self], inMemory: true)
}
