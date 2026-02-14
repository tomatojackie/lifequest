// MARK: - TarotResultView.swift
import SwiftUI
import SwiftData

/// 塔罗抽卡结果页
/// 展示用户抽中的命运任务
struct TarotResultView: View {
    // MARK: - Dependencies
    
    @Environment(AppFlowController.self) private var flowController
    @Environment(\.modelContext) private var modelContext
    @Query private var userProgresses: [UserProgress]
    
    // MARK: - Properties
    
    /// 从 FlowController 获取的任务
    private var task: TarotTask? {
        flowController.lastDrawnTarotTask
    }
    
    @State private var isAppearing = false
    
    // MARK: - Private Methods
    
    private var canReject: Bool {
        guard let progress = userProgresses.first else { return true }
        guard let lastRejection = progress.lastTarotRejectionDate else { return true }
        return !Calendar.current.isDateInToday(lastRejection)
    }
    
    private func rejectChallenge() {
        guard canReject else { return }
        
        // 1. 更新拒绝记录
        if let progress = userProgresses.first {
            progress.lastTarotRejectionDate = Date()
        } else {
            let progress = UserProgress()
            progress.lastTarotRejectionDate = Date()
            modelContext.insert(progress)
        }
        
        // 2. 重置流程并返回 (这里简化为返回主页，实际可能需要通知 FlowController 重置)
        // 假设 FlowController 有 resetTarot() 方法，或者直接返回让用户重新进
        flowController.resetTarotFlow() // 需在 FlowController 实现或模拟
    }

    private func acceptChallenge() {
        guard let task = task else {
            flowController.goToMainHub()
            return
        }
        
        // 1. 获取或创建 UserProgress
        let progress: UserProgress
        if let existing = userProgresses.first {
            progress = existing
        } else {
            progress = UserProgress()
            modelContext.insert(progress)
        }
        
        // 2. 生成主要任务
        let mainTask = ActiveTask(
            title: task.title,
            taskDescription: task.description,
            xpReward: task.xp,
            sourceTarotTaskID: task.id
        )
        mainTask.userProgress = progress
        modelContext.insert(mainTask)
        
        // 3. 生成衍生任务 (Reflection)
        let reflectionTask = ActiveTask(
            title: "反思: \(task.title)",
            taskDescription: "记录完成 \(task.title) 后的感想与收获。",
            xpReward: max(10, task.xp / 2),
            sourceTarotTaskID: task.id
        )
        reflectionTask.userProgress = progress
        modelContext.insert(reflectionTask)
        
        // 4. 生成衍生任务 (Preparation - 50% 概率)
        if Bool.random() {
            let prepTask = ActiveTask(
                title: "准备: \(task.title)",
                taskDescription: "为 \(task.title) 做好必要的准备工作。",
                xpReward: max(5, task.xp / 5),
                sourceTarotTaskID: task.id
            )
            prepTask.userProgress = progress
            modelContext.insert(prepTask)
        }
        
        print("TarotResultView: 已生成 ActiveTasks 并保存")
        
        // 5. 跳转
        flowController.goToMainHub()
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            // 背景
            Color.black.ignoresSafeArea()
            
            // 神秘光晕
            RadialGradient(
                gradient: Gradient(colors: [Color.purple.opacity(0.3), Color.black]),
                center: .top,
                startRadius: 100,
                endRadius: 800
            )
            .ignoresSafeArea()
            
            if let task = task {
                VStack(spacing: 30) {
                    // 标题
                    Text("YOUR DESTINY")
                        .font(.system(size: 24, weight: .bold, design: .serif))
                        .foregroundStyle(.white.opacity(0.8))
                        .tracking(4)
                        .padding(.top, 40)
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: isAppearing ? 0 : -20)
                    
                    Spacer()
                    
                    // 卡牌展示 (正面)
                    TarotCardView(
                        task: task,
                        isRevealed: true,
                        personalityType: .default // 可以根据用户设置调整
                    )
                    .frame(width: 240)
                    .shadow(color: .purple.opacity(0.5), radius: 30, x: 0, y: 0)
                    .rotation3DEffect(
                        .degrees(isAppearing ? 0 : 10),
                        axis: (x: 0, y: 1, z: 0)
                    )
                    .scaleEffect(isAppearing ? 1 : 0.9)
                    
                    Spacer()
                    
                    // 任务详情
                    VStack(spacing: 16) {
                        Text(task.title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                        
                        Text(task.description)
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                        
                        HStack(spacing: 20) {
                            Label("\(task.xp) XP", systemImage: "star.fill")
                                .foregroundStyle(.yellow)
                            
                            Label(task.difficultyLabel, systemImage: "flame.fill")
                                .foregroundStyle(.orange)
                        }
                        .font(.subheadline)
                        .padding(.top, 8)
                    }
                    .opacity(isAppearing ? 1 : 0)
                    .offset(y: isAppearing ? 0 : 20)
                    
                    Spacer()
                    
                    // 返回按钮
                    VStack(spacing: 16) {
                        Button(action: {
                            acceptChallenge()
                        }) {
                            Text("Accept Challenge")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.white)
                                .cornerRadius(12)
                        }
                        
                        // 拒绝按钮 (总是显示，但根据限额状态变化)
                        Button(action: {
                            if canReject {
                                rejectChallenge()
                            }
                        }) {
                            HStack {
                                Text(canReject ? "Reject & Redraw" : "Daily Limit Reached")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(canReject ? .red : .gray)
                                
                                if !canReject {
                                    Image(systemName: "lock.fill")
                                        .font(.caption)
                                        .foregroundStyle(.gray)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(canReject ? Color.red.opacity(0.1) : Color.gray.opacity(0.1))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(canReject ? Color.red.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
                            )
                        }
                        .disabled(!canReject)
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)
                    .opacity(isAppearing ? 1 : 0)
                }
            } else {
                // 异常情况：无数据
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundStyle(.red)
                    Text("No fate found.")
                        .foregroundStyle(.gray)
                    Button("Return") {
                        flowController.goToMainHub()
                    }
                }
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 1.0)) {
                isAppearing = true
            }
        }
    }
}

// MARK: - Preview

#Preview {
    TarotResultView()
        .environment({
            let container = try! ModelContainer(for: UserProfile.self)
            let controller = AppFlowController(modelContext: container.mainContext)
            controller.lastDrawnTarotTask = TarotTask.mocks[0]
            return controller
        }())
}
