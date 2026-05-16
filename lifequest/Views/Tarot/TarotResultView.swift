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
                ScrollView(showsIndicators: false) {
                    GeometryReader { geo in
                        ZStack {
                            // 1. Dynamic Atmosphere Background
                            backgroundLayer(task: task)
                                .blur(radius: values.blurRadius)
                                .animation(.easeInOut(duration: 0.5), value: values.blurRadius)
                        }
                        .frame(height: geo.size.height)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .ignoresSafeArea()
                    }
                    .frame(height: 0)

                    VStack(spacing: 0) {
                        // Top Spacer for final layout - 使用 safeAreaInset 友好的高度
                        Spacer().frame(height: 80)

                        // Card Container
                        ZStack {
                            // Back (Pattern)
                            CardBackView()
                                .frame(width: 220, height: 370)
                                .rotation3DEffect(
                                    .degrees(0),
                                    axis: (x: 0.0, y: 1.0, z: 0.0)
                                )
                                .opacity(values.rotation < 90 ? 1 : 0)

                            // Front (Content)
                            CardFrontView(task: task, style: PersonalityStyleAdapter(type: .default))
                                .frame(width: 220, height: 370)
                                .rotation3DEffect(
                                    .degrees(180),
                                    axis: (x: 0.0, y: 1.0, z: 0.0)
                                )
                                .opacity(values.rotation >= 90 ? 1 : 0)

                            // Inner Glow (Flash at 90 deg)
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.white, lineWidth: 2)
                                .background(Color.white.opacity(0.2))
                                .opacity(values.innerGlowOpacity)
                                .blendMode(.plusLighter)
                                .frame(width: 220, height: 370)
                        }
                        .rotation3DEffect(
                            .degrees(values.rotation),
                            axis: (x: 0.0, y: 1.0, z: 0.0),
                            perspective: 0.6
                        )
                        .scaleEffect(values.scale)
                        .offset(y: values.verticalOffset)
                        .shadow(
                            color: Color.black.opacity(0.1),
                            radius: 15,
                            x: 0,
                            y: 5
                        )

                        // Information Flow
                        if animationTrigger {
                            contentInfoLayer(task: task)
                                .opacity(values.contentOpacity)
                                .offset(y: (1 - values.contentOpacity) * 20)
                        } else {
                            Spacer().frame(height: 200)
                        }

                        Spacer().frame(height: 20)
                    }
                    .padding(.bottom, 20)
                }
            } keyframes: { _ in
                KeyframeTrack(\.verticalOffset) {
                    SpringKeyframe(0, duration: 0.8, spring: .init(response: 0.6, dampingRatio: 0.8))
                }

                KeyframeTrack(\.scale) {
                    LinearKeyframe(1.0, duration: 0.1)
                    CubicKeyframe(0.97, duration: 0.35)
                    CubicKeyframe(1.0, duration: 0.35)
                }

                KeyframeTrack(\.rotation) {
                    LinearKeyframe(0, duration: 0.1)
                    CubicKeyframe(180, duration: 0.7)
                }

                KeyframeTrack(\.innerGlowOpacity) {
                    LinearKeyframe(0, duration: 0.1)
                    CubicKeyframe(0.6, duration: 0.35)
                    CubicKeyframe(0, duration: 0.35)
                }

                KeyframeTrack(\.blurRadius) {
                    LinearKeyframe(0, duration: 1.0)
                }

                KeyframeTrack(\.contentOpacity) {
                    LinearKeyframe(0, duration: 0.7)
                    CubicKeyframe(1.0, duration: 0.3)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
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
            sourceTarotTaskID: task.id
        )
        mainTask.userProgress = progress
        modelContext.insert(mainTask)
        
        flowController.goToMainHub(targetTab: 1)
    }
}

#Preview {
    TarotResultView()
}
