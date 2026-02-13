// MARK: - TarotResultView.swift
import SwiftUI
import SwiftData

/// 塔罗抽卡结果页
/// 展示用户抽中的命运任务
struct TarotResultView: View {
    // MARK: - Dependencies
    
    @Environment(AppFlowController.self) private var flowController
    
    // MARK: - Properties
    
    /// 从 FlowController 获取的任务
    private var task: TarotTask? {
        flowController.lastDrawnTarotTask
    }
    
    @State private var isAppearing = false
    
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
                    Button(action: {
                        flowController.goToMainHub()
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
