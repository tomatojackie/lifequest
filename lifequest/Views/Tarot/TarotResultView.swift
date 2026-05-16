// MARK: - TarotResultView.swift
import SwiftUI
import SwiftData

/// 塔罗抽卡结果页
/// 展示用户抽中的命运任务
/// 优化交互流程：使用 KeyframeAnimator 实现连贯的物理感应动效
struct TarotResultView: View {
    // MARK: - Dependencies
    
    @Environment(AppFlowController.self) private var flowController
    @Environment(\.modelContext) private var modelContext
    @Query private var userProgresses: [UserProgress]
    
    // MARK: - Properties
    
    private var task: TarotTask? {
        flowController.lastDrawnTarotTask
    }
    
    // MARK: - Animation State
    
    struct AnimationValues {
        var scale: Double = 1.0
        var verticalOffset: Double = 300 // 初始在底部 (300)
        var rotation: Double = 0
        var innerGlowOpacity: Double = 0
        var blurRadius: Double = 0
        var contentOpacity: Double = 0
    }
    
    @State private var animationTrigger = false
    
    // MARK: - Body
    
    var body: some View {
        if let task = task {
            KeyframeAnimator(
                initialValue: AnimationValues(),
                trigger: animationTrigger
            ) { values in
                ZStack {
                    // 1. Background - full screen
                    backgroundLayer(task: task)
                        .blur(radius: values.blurRadius)
                        .ignoresSafeArea()

                    // 2. Content
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            Spacer().frame(height: 70)

                            // Card Container
                            ZStack {
                                // Back
                                CardBackView()
                                    .frame(width: 200, height: 335)
                                    .rotation3DEffect(
                                        .degrees(0),
                                        axis: (x: 0.0, y: 1.0, z: 0.0)
                                    )
                                    .opacity(values.rotation < 90 ? 1 : 0)

                                // Front
                                CardFrontView(task: task, style: PersonalityStyleAdapter(type: .default))
                                    .frame(width: 200, height: 335)
                                    .rotation3DEffect(
                                        .degrees(180),
                                        axis: (x: 0.0, y: 1.0, z: 0.0)
                                    )
                                    .opacity(values.rotation >= 90 ? 1 : 0)

                                // Inner Glow at 90°
                                RoundedRectangle(cornerRadius: 16)
                                    .strokeBorder(Color.white, lineWidth: 2)
                                    .background(Color.white.opacity(0.15))
                                    .opacity(values.innerGlowOpacity)
                                    .blendMode(.plusLighter)
                                    .frame(width: 200, height: 335)
                            }
                            .rotation3DEffect(
                                .degrees(values.rotation),
                                axis: (x: 0.0, y: 1.0, z: 0.0),
                                perspective: 0.6
                            )
                            .scaleEffect(values.scale)
                            .offset(y: values.verticalOffset)
                            .shadow(
                                color: Color.black.opacity(0.12),
                                radius: 20,
                                x: 0,
                                y: 8
                            )

                            // Information Flow
                            contentInfoLayer(task: task)
                                .opacity(values.contentOpacity)
                                .offset(y: (1 - values.contentOpacity) * 30)

                            Spacer().frame(height: 40)
                        }
                        .padding(.bottom, 20)
                    }
                }
            } keyframes: { _ in
                // 卡片从下方飞入
                KeyframeTrack(\.verticalOffset) {
                    SpringKeyframe(0, duration: 0.9, spring: .init(response: 0.65, dampingRatio: 0.75))
                }

                // 挤压-拉伸-回弹
                KeyframeTrack(\.scale) {
                    LinearKeyframe(1.0, duration: 0.15)
                    CubicKeyframe(0.95, duration: 0.15)   // anticipation 挤压
                    CubicKeyframe(1.03, duration: 0.35)   // overshoot 拉伸
                    CubicKeyframe(1.0, duration: 0.35)    // settle 回弹
                }

                // 翻转：预备→过冲→回弹
                KeyframeTrack(\.rotation) {
                    LinearKeyframe(0, duration: 0.15)
                    CubicKeyframe(-10, duration: 0.15)    // 向后预备
                    CubicKeyframe(195, duration: 0.45)    // 快速翻转过冲
                    CubicKeyframe(180, duration: 0.3)     // 回弹到位
                }

                // 闪光：翻转经过 90° 时最强
                KeyframeTrack(\.innerGlowOpacity) {
                    LinearKeyframe(0, duration: 0.15)
                    CubicKeyframe(0.8, duration: 0.3)     // 峰值
                    CubicKeyframe(0, duration: 0.3)       // 消退
                    CubicKeyframe(0.15, duration: 0.2)    // 微光残留
                    CubicKeyframe(0, duration: 0.25)      // 完全消失
                }

                // 背景轻微模糊（聚焦到卡片）
                KeyframeTrack(\.blurRadius) {
                    LinearKeyframe(0, duration: 1.1)
                    CubicKeyframe(3, duration: 0.3)
                }

                // 内容延迟优雅出现
                KeyframeTrack(\.contentOpacity) {
                    LinearKeyframe(0, duration: 1.0)
                    CubicKeyframe(1.0, duration: 0.4)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    animationTrigger = true
                }
            }
        } else {
            Color.black.ignoresSafeArea()
        }
    }
    
    // MARK: - Subviews & Helpers
    
    private func backgroundLayer(task: TarotTask) -> some View {
        ZStack {
            // Background - Pure White
            Color.white.ignoresSafeArea()
            
            // Geometric Shapes - 3-5% Opacity
            GeometricBackgroundView()
                .opacity(0.04)
        }
    }
    
    private func contentInfoLayer(task: TarotTask) -> some View {
        VStack(spacing: 24) {
            Spacer().frame(height: 20)
            
            VStack(spacing: 8) {
                Text(task.tarotSymbol.uppercased())
                    .font(.caption)
                    .fontWeight(.bold)
                    .tracking(2)
                    .foregroundStyle(.secondary)
                
                Text(task.title)
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
            }
            
            Text(task.description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .lineLimit(4)
            
            // Actions
            VStack(spacing: 16) {
                Button(action: acceptChallenge) {
                    Text("Accept Destiny")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity) // 修复按钮宽度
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
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .strokeBorder(Color.red.opacity(0.3), lineWidth: 1)
                            )
                    }
                } else {
                    Text("Daily Limit Reached")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.secondary.opacity(0.3), lineWidth: 1)
                        )
                }
            }
            .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Logic
    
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
            sourceTarotTaskID: task.id,
            duration: TimeInterval(task.durationMinutes * 60)
        )
        mainTask.userProgress = progress
        modelContext.insert(mainTask)
        
        flowController.goToMainHub(targetTab: 1)
    }
}

#Preview {
    TarotResultView()
}
