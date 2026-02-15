// MARK: - TarotResultView.swift
import SwiftUI
import SwiftData

/// 塔罗抽卡结果页
/// 展示用户抽中的命运任务
/// 优化交互流程：3D翻转 -> 空间展开 -> 信息流式加载
struct TarotResultView: View {
    // MARK: - Dependencies
    
    @Environment(AppFlowController.self) private var flowController
    @Environment(\.modelContext) private var modelContext
    @Query private var userProgresses: [UserProgress]
    
    // MARK: - Properties
    
    private var task: TarotTask? {
        flowController.lastDrawnTarotTask
    }
    
    // Animation States
    @State private var viewState: ViewState = .initial
    @Namespace private var animationNamespace
    
    enum ViewState {
        case initial    // 卡牌居中，背面
        case flipping   // 卡牌翻转中
        case expanded   // 卡牌上移，信息展示
    }
    
    // MARK: - Private Methods
    
    private var canReject: Bool {
        guard let progress = userProgresses.first else { return true }
        guard let lastRejection = progress.lastTarotRejectionDate else { return true }
        return !Calendar.current.isDateInToday(lastRejection)
    }
    
    private func rejectChallenge() {
        guard canReject else { return }
        if let progress = userProgresses.first {
            progress.lastTarotRejectionDate = Date()
        } else {
            let progress = UserProgress()
            progress.lastTarotRejectionDate = Date()
            modelContext.insert(progress)
        }
        flowController.resetTarotFlow()
    }

    private func acceptChallenge() {
        guard let task = task else {
            flowController.goToMainHub()
            return
        }
        
        let progress: UserProgress
        if let existing = userProgresses.first {
            progress = existing
        } else {
            progress = UserProgress()
            modelContext.insert(progress)
        }
        
        let mainTask = ActiveTask(
            title: task.title,
            taskDescription: task.description,
            xpReward: task.xp,
            sourceTarotTaskID: task.id
        )
        mainTask.userProgress = progress
        modelContext.insert(mainTask)
        
        flowController.goToMainHub()
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            // 1. Dynamic Atmosphere Background
            backgroundLayer
            
            if let task = task {
                VStack(spacing: 0) {
                    // 2. Spatial Layout
                    
                    // Top Spacer: Shrinks when expanded
                    Spacer()
                        .frame(height: viewState == .expanded ? 60 : nil)
                    
                    // Card Area
                    TarotCardView(
                        task: task,
                        isRevealed: viewState != .initial, // Flip trigger
                        personalityType: .default
                    )
                    .frame(width: 240) // Fixed size for consistency
                    // 3D Rotation handled inside TarotCardView
                    // Spatial Expansion: Scale down slightly when moving up
                    .scaleEffect(viewState == .expanded ? 0.9 : 1.0)
                    .shadow(
                        color: getThemeColor(for: task).opacity(viewState == .expanded ? 0.4 : 0.2),
                        radius: viewState == .expanded ? 30 : 10,
                        x: 0,
                        y: 10
                    )
                    .onTapGesture {
                        // Debug or interaction if needed
                    }
                    
                    // Bottom Spacer or Content
                    if viewState == .expanded {
                        // 3. Information Flow
                        contentInfoLayer(task: task)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        Spacer()
                    }
                }
                .padding(.bottom, 30) // Safe area padding
            }
        }
        .onAppear {
            startAnimationSequence()
        }
    }
    
    // MARK: - Subviews
    
    private var backgroundLayer: some View {
        ZStack {
            // Base - Light background
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            
            // Dynamic Atmosphere Gradient
            if let task = task {
                ZStack {
                    // Primary Glow
                    RadialGradient(
                        gradient: Gradient(colors: [
                            getThemeColor(for: task).opacity(viewState == .initial ? 0.2 : 0.4),
                            Color.clear
                        ]),
                        center: .top,
                        startRadius: 20,
                        endRadius: 600
                    )
                    
                    // Secondary Ambient Light
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(0.6),
                            Color.clear
                        ]),
                        center: .center,
                        startRadius: 100,
                        endRadius: 500
                    )
                }
                .ignoresSafeArea()
                .blur(radius: 60) // Soften the gradient for atmosphere
                .animation(.easeInOut(duration: 1.0), value: viewState)
            }
        }
    }
    
    private func contentInfoLayer(task: TarotTask) -> some View {
        VStack(spacing: 24) {
            Spacer().frame(height: 20)
            
            // Title & Symbol
            VStack(spacing: 8) {
                Text(task.tarotSymbol.uppercased())
                    .font(.caption)
                    .fontWeight(.bold)
                    .tracking(2)
                    .foregroundStyle(.secondary)
                    .opacity(0)
                    .animation(.easeOut(duration: 0.5).delay(0.2), value: viewState) // Stagger 1
                
                Text(task.title)
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
            }
            .transition(.push(from: .bottom))
            
            // Description
            Text(task.description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .lineLimit(4)
                .transition(.push(from: .bottom))
            
            // Stats Grid
            HStack(spacing: 40) {
                statItem(icon: "star.fill", value: "\(task.xp)", label: "XP", color: .orange)
                statItem(icon: "flame.fill", value: task.difficultyLabel, label: "DIFFICULTY", color: .red)
            }
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
            )
            .transition(.scale.combined(with: .opacity))
            
            Spacer()
            
            // Actions
            VStack(spacing: 16) {
                Button(action: acceptChallenge) {
                    Text("Accept Destiny")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.black)
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                }
                
                if canReject {
                    Button(action: rejectChallenge) {
                        Text("Reject & Redraw")
                            .font(.subheadline)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                } else {
                    Text("Daily Limit Reached")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 20)
        }
    }
    
    private func statItem(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            Text(value)
                .font(.headline)
                .fontWeight(.bold)
            
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fontWeight(.semibold)
        }
        .frame(width: 80)
    }
    
    // MARK: - Logic & Animation
    
    private func startAnimationSequence() {
        // Step 1: Initial Delay (Card enters centered, face down)
        // Already at .initial state
        
        // Step 2: Flip (0.2s delay - Snappier)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                viewState = .flipping
            }
            
            // Step 3: Expand & Flow (Wait for flip to halfway)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) {
                    viewState = .expanded
                }
            }
        }
    }
    
    private func getThemeColor(for task: TarotTask) -> Color {
        // Simple mapping logic
        if task.tarotSymbol.contains("Sun") { return .orange }
        if task.tarotSymbol.contains("Moon") { return .purple }
        if task.tarotSymbol.contains("Star") { return .blue }
        if task.arcanaType == .major { return .purple }
        return .blue
    }
}

// MARK: - Preview
#Preview {
    TarotResultView()
}
