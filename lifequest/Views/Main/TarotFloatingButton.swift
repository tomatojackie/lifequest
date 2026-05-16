// MARK: - TarotFloatingButton.swift (Optimized Premium Animation Version)
import SwiftUI

/// 塔罗牌悬浮按钮 - 具有高级动画效果的浮动按钮
/// 包含：呼吸光晕、旋转缩放、冲击波效果、粒子效果
struct TarotFloatingButton: View {
    @Environment(MainViewState.self) private var viewState
    
    // MARK: - Animation States
    @State private var isAnimating = false
    @State private var rotationAngle: Double = 0
    @State private var scaleEffect: CGFloat = 1.0
    @State private var gradientColors: [Color] = [.purple, .blue]
    
    // MARK: - Premium Animation States
    @State private var isPulsing = false
    @State private var glowOpacity: Double = 0.0
    @State private var rippleScale: CGFloat = 0.1
    @State private var rippleOpacity: Double = 1.0
    @State private var particleCount: Int = 0
    @State private var showParticles = false
    
    // MARK: - Particle System
    private let particleColors: [Color] = [.purple, .blue, .cyan, .pink, .yellow]
    private let maxParticles = 12
    
    var body: some View {
        Button(action: handleTap) {
            ZStack {
                // MARK: - Layer 1: Outer Ripple Effect (冲击波效果)
                if isAnimating {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [.purple.opacity(0.5), .blue.opacity(0.3)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 2
                            )
                            .frame(width: 64, height: 64)
                            .scaleEffect(rippleScale + CGFloat(index) * 0.5)
                            .opacity(rippleOpacity - Double(index) * 0.3)
                            .animation(
                                .easeOut(duration: 1.0 + Double(index) * 0.2)
                                .delay(Double(index) * 0.1),
                                value: rippleScale
                            )
                    }
                }
                
                // MARK: - Layer 2: Breathing Glow (呼吸光晕)
                if !isAnimating {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    .purple.opacity(0.3),
                                    .blue.opacity(0.2),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 20,
                                endRadius: 50
                            )
                        )
                        .frame(width: 100, height: 100)
                        .scaleEffect(isPulsing ? 1.3 : 0.9)
                        .opacity(glowOpacity)
                        .animation(
                            .easeInOut(duration: 2.0)
                            .repeatForever(autoreverses: true),
                            value: isPulsing
                        )
                }
                
                // MARK: - Layer 3: Rotating Outer Ring (旋转光环)
                if !isAnimating {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .trim(from: 0.0, to: 0.3)
                            .stroke(
                                LinearGradient(
                                    colors: [.purple.opacity(0.6), .clear],
                                    startPoint: .top,
                                    endPoint: .trailing
                                ),
                                style: StrokeStyle(lineWidth: 2, lineCap: .round)
                            )
                            .frame(width: 72, height: 72)
                            .rotationEffect(.degrees(rotationAngle + Double(index) * 120))
                            .animation(
                                .linear(duration: 3.0)
                                .repeatForever(autoreverses: false),
                                value: rotationAngle
                            )
                    }
                }
                
                // MARK: - Layer 4: Main Button Body (主按钮体)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: gradientColors,
                            center: .center,
                            startRadius: 5,
                            endRadius: 32
                        )
                    )
                    .frame(width: 64, height: 64)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.6), .clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    )
                    .shadow(
                        color: .purple.opacity(isAnimating ? 0.6 : 0.3),
                        radius: isAnimating ? 20 : 10,
                        x: 0,
                        y: isAnimating ? 10 : 5
                    )
                    .scaleEffect(scaleEffect)
                    .rotationEffect(.degrees(rotationAngle))
                    .animation(
                        .spring(response: 0.5, dampingFraction: 0.6, blendDuration: 0.5),
                        value: scaleEffect
                    )
                    .animation(
                        .spring(response: 0.8, dampingFraction: 0.7),
                        value: rotationAngle
                    )
                
                // MARK: - Layer 5: Particle Effects (粒子效果)
                if showParticles {
                    ForEach(0..<particleCount, id: \.self) { index in
                        ParticleView(
                            index: index,
                            totalCount: particleCount,
                            color: particleColors[index % particleColors.count]
                        )
                        .animation(
                            .easeOut(duration: 1.2)
                            .delay(Double(index) * 0.05),
                            value: showParticles
                        )
                    }
                }
                
                // MARK: - Layer 6: Icon (图标)
                Image(systemName: "sparkles")
                    .font(.system(size: 24, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, .white.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(scaleEffect)
                    .rotationEffect(.degrees(rotationAngle * 0.5))
                    .animation(
                        .spring(response: 0.5, dampingFraction: 0.6),
                        value: scaleEffect
                    )
                
                // MARK: - Layer 7: Inner Glow (内部光晕)
                if isAnimating {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.white.opacity(0.6), .clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 20
                            )
                        )
                        .frame(width: 40, height: 40)
                        .opacity(rippleOpacity)
                        .animation(.easeOut(duration: 0.5), value: rippleOpacity)
                }
            }
            .drawingGroup() // 优化复杂动画的渲染性能
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear {
            startBreathingAnimation()
            startRotationAnimation()
        }
    }
    
    // MARK: - Animation Methods
    
    /// 启动呼吸动画（光晕效果）
    private func startBreathingAnimation() {
        withAnimation(
            .easeInOut(duration: 2.0)
            .repeatForever(autoreverses: true)
        ) {
            isPulsing = true
            glowOpacity = 0.6
        }
    }
    
    /// 启动旋转动画（光环效果）
    private func startRotationAnimation() {
        withAnimation(
            .linear(duration: 3.0)
            .repeatForever(autoreverses: false)
        ) {
            rotationAngle = 360
        }
    }
    
    /// 处理按钮点击
    private func handleTap() {
        // 1. 触发重型震动反馈（多重反馈增加质感）
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
        
        // 延迟触发第二次震动，增加层次感
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            let lightGenerator = UIImpactFeedbackGenerator(style: .light)
            lightGenerator.impactOccurred()
        }
        
        // 2. 启动按钮主动画
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6, blendDuration: 0.5)) {
            isAnimating = true
            scaleEffect = 1.2
            rotationAngle += 360 // 相对旋转，而非绝对赋值
            gradientColors = [.yellow, .orange, .purple, .pink] // 多彩渐变
        }
        
        // 3. 启动冲击波效果
        withAnimation(.easeOut(duration: 1.0)) {
            rippleScale = 2.5
            rippleOpacity = 0.0
        }
        
        // 4. 启动粒子效果
        particleCount = maxParticles
        withAnimation(.easeOut(duration: 0.3)) {
            showParticles = true
        }
        
        // 5. 延迟后重置部分动画状态，并触发页面跳转
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            // 页面跳转
            viewState.isTarotSheetPresented = true
            
            // 重置缩放和渐变
            withAnimation(.easeOut(duration: 0.4)) {
                scaleEffect = 1.0
                gradientColors = [.purple, .blue]
            }
            
            // 重置冲击波
            rippleScale = 0.1
            rippleOpacity = 1.0
            
            // 完全重置状态
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeOut(duration: 0.3)) {
                    isAnimating = false
                    showParticles = false
                    particleCount = 0
                }
            }
        }
    }
}

// MARK: - Particle View (粒子视图)

/// 单个粒子视图 - 从按钮中心向外扩散
private struct ParticleView: View {
    let index: Int
    let totalCount: Int
    let color: Color
    
    @State private var offset: CGSize = .zero
    @State private var opacity: Double = 1.0
    @State private var scale: CGFloat = 1.0
    
    private var angle: Double {
        Double(index) / Double(totalCount) * 360.0
    }
    
    private var distance: CGFloat {
        50.0 + CGFloat(index % 3) * 10.0
    }
    
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 6, height: 6)
            .offset(offset)
            .opacity(opacity)
            .scaleEffect(scale)
            .onAppear {
                // 计算粒子飞散方向
                let radians = angle * .pi / 180.0
                offset = CGSize(
                    width: cos(radians) * distance,
                    height: sin(radians) * distance
                )
                opacity = 0.0
                scale = 0.1
            }
    }
}

// MARK: - Preview
#Preview {
    ZStack {
        Color.gray.opacity(0.2)
            .ignoresSafeArea()
        
        TarotFloatingButton()
            .environment(MainViewState())
    }
}
