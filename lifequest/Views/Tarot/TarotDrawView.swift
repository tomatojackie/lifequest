// MARK: - TarotDrawView.swift
import SwiftUI
import SwiftData

/// 塔罗牌抽取视图
/// 核心交互界面：抽牌、洗牌、翻牌
/// 优化版本：增加3D翻转、光效、粒子效果、流畅过渡动画和触感反馈
struct TarotDrawView: View {
    // MARK: - Dependencies
    
    @State private var deckEngine = TarotDeckEngine()
    @State private var coordinator = TarotAnimationCoordinator()
    @Environment(AppFlowController.self) private var flowController
    @Environment(\.dismiss) private var dismiss
    
    // 使用 ContextMonitor (单例)
    private var contextMonitor = ContextMonitor.shared
    
    // MARK: - State
    
    @Namespace private var animationNamespace
    @State private var drawnTasks: [TarotTask] = []
    
    // 动画增强状态
    @State private var glowOpacity: Double = 0.0
    @State private var particleSystem: ParticleSystem = ParticleSystem()
    @State private var cardFlipRotation: Double = 0.0
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            // 背景 - Mesh Gradient + Stardust
            GeometricBackgroundView()
            
            VStack {
                // 顶部导航栏 (包含退出按钮和标题)
                ZStack {
                    // 退出按钮 (左上角)
                    HStack {
                        Button(action: {
                            dismiss()
                            flowController.goToMainHub()
                        }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.secondary)
                                .padding(8)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    
                    // 标题 (居中)
                    if coordinator.phase == .idle {
                        Text("Draw Your Fate")
                            .font(.system(size: 24, weight: .semibold, design: .serif))
                            .foregroundColor(Color(hex: "1C1C1E"))
                            .tracking(2)
                            .transition(.opacity.combined(with: .scale(scale: 0.8)))
                    } else if case .revealing = coordinator.phase {
                        Text("Fate Revealed")
                            .font(.system(size: 24, weight: .semibold, design: .serif))
                            .foregroundColor(Color(hex: "1C1C1E"))
                            .tracking(2)
                            .transition(.opacity.combined(with: .scale(scale: 0.8)))
                    }
                }
                .padding(.top, 60)
                
                Spacer()
                
                // 卡牌区域 - 使用 drawingGroup 优化性能
                ZStack {
                    if coordinator.phase == .idle {
                        // 初始状态：显示牌堆背面（增强动画）
                        idleDeckView
                    } else {
                        // 抽卡动画区域
                        cardsLayer
                            .drawingGroup() // 优化渲染性能
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                Spacer()
                
                // 底部占位，保持布局平衡
                Color.clear.frame(height: 50)
            }
        }
        .onChange(of: coordinator.phase) { _, newPhase in
            if newPhase == .completed {
                navigateToResult()
            }
        }
        .onAppear {
            // 预加载卡组
            deckEngine.loadDeck(TarotTask.mocks, context: contextMonitor.currentContext)
        }
    }
    
    // MARK: - Idle Deck View (初始牌堆视图)

    private var idleDeckView: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                // 牌堆背面（多层叠加效果）
                ForEach(0..<3) { index in
                    TarotCardBackView()
                        .frame(width: 180, height: 300)
                        .rotationEffect(.degrees(Double(index - 1) * 2))
                        .offset(x: CGFloat(index - 1) * 3, y: CGFloat(index - 1) * 2)
                        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                }

                // 主牌堆
                TarotCardBackView()
                    .frame(width: 180, height: 300)
                    .shadow(color: Color(hex: "F3E5AB").opacity(glowOpacity), radius: 20, x: 0, y: 0)
                    .overlay(
                        // 光效层
                        RoundedRectangle(cornerRadius: 16)
                            .fill(
                                RadialGradient(
                                    colors: [Color(hex: "F3E5AB").opacity(glowOpacity * 0.6), Color.clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: 100
                                )
                            )
                            .blur(radius: 10)
                    )
                    .scaleEffect(glowOpacity == 0.6 ? 1.02 : 1.0) // 轻微脉动效果
                    .onTapGesture {
                        startDrawing()
                    }
                    .onAppear {
                        // 启动呼吸光效动画
                        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                            glowOpacity = 0.6
                        }
                    }
            }

            // 提示文字 - 使用固定布局避免截断
            Text("Tap to Shuffle")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .tracking(1)
                .foregroundColor(Color.gray)
                .padding(.top, 32)

            Spacer()
        }
    }
    
    // MARK: - Subviews
    
    private var cardsLayer: some View {
        ZStack {
            // 粒子效果层
            if case .shuffling = coordinator.phase {
                particleSystem
                    .frame(width: 300, height: 400)
                    .allowsHitTesting(false)
            }
            
            if case .revealing(let id) = coordinator.phase {
                // 翻牌阶段：使用 ZStack 绝对定位确保居中
                ForEach(Array(drawnTasks.enumerated()), id: \.element.id) { (index, task) in
                    let isSelected = task.id == id
                    
                    if isSelected {
                        TarotCardView(
                            task: task,
                            isRevealed: false,
                            namespace: animationNamespace,
                            matchedGeometryID: "card_\(task.id)"
                        )
                        .frame(width: 180)
                        .scaleEffect(1.33) // 匹配 ResultView 的宽度 (180 * 1.33 ≈ 240)
                        .offset(y: 180) // 移动到屏幕下方，模拟 ResultView 的起始位置
                        .zIndex(100)
                        .onTapGesture {
                            coordinator.returnToSelection()
                        }
                        .transition(
                            .asymmetric(
                                insertion: .scale(scale: 0.1).combined(with: .opacity),
                                removal: .scale(scale: 1.33).combined(with: .opacity)
                            )
                        )
                    }
                }
            } else {
                // 洗牌与选牌阶段（增强动画）
                ZStack {
                    ForEach(Array(drawnTasks.enumerated()), id: \.element.id) { (index, task) in
                        let isSelected = coordinator.selectedCardID == task.id
                        let isOther = coordinator.selectedCardID != nil && !isSelected
                        
                        TarotCardView(
                            task: task,
                            isRevealed: false,
                            namespace: animationNamespace,
                            matchedGeometryID: "card_\(task.id)"
                        )
                        .frame(width: 180)
                        // 位置与旋转逻辑（增强版）
                        .offset(x: getCardXOffset(index: index), y: getCardYOffset(index: index))
                        .rotation3DEffect(
                            getCard3DRotation(index: index),
                            axis: (x: 0, y: 1, z: 0),
                            perspective: 0.3
                        )
                        .scaleEffect(getCardScale(index: index, isSelected: isSelected, isOther: isOther))
                        .opacity(isOther ? coordinator.otherCardsOpacity : 1.0)
                        .zIndex(Double(index))
                        .overlay(
                            // 选中时的发光效果
                            isSelected ?
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(
                                    LinearGradient(
                                        colors: [Color(hex: "F3E5AB"), Color(hex: "E6E6FA")],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 3
                                )
                                .shadow(color: Color(hex: "F3E5AB").opacity(0.8), radius: 15, x: 0, y: 0)
                            : nil
                        )
                        .onTapGesture {
                            if coordinator.phase == .readyToSelect {
                                // 触感反馈
                                let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                                impactFeedback.impactOccurred()
                                
                                coordinator.selectCard(task.id)
                            }
                        }
                        .allowsHitTesting(coordinator.phase == .readyToSelect)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: coordinator.phase)
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func startDrawing() {
        let cards = deckEngine.draw(count: 3, context: contextMonitor.currentContext)
        self.drawnTasks = cards
        
        // 触感反馈 - 开始洗牌
        let impactFeedback = UIImpactFeedbackGenerator(style: .heavy)
        impactFeedback.impactOccurred()
        
        // 启动粒子效果
        particleSystem.triggerParticles()
        
        coordinator.startDrawing()
    }
    
    private func navigateToResult() {
        if let selectedID = coordinator.selectedCardID,
           let task = drawnTasks.first(where: { $0.id == selectedID }) {
            flowController.lastDrawnTarotTask = task
            flowController.goToTarotResult()
        }
    }
    
    // MARK: - Animation Logic (增强版)
    
    private func getCardXOffset(index: Int) -> CGFloat {
        let count = drawnTasks.count
        let mid = Double(count - 1) / 2.0
        let i = Double(index)
        
        switch coordinator.phase {
        case .shuffling:
            switch coordinator.shuffleStage {
            case .spread:
                // 阶段1：展开 (左右展开) - 增加弹性效果
                return CGFloat((i - mid) * 70.0)
            case .interleave:
                // 阶段2：交错 (卡牌交替移动)
                let tick = Double(coordinator.shuffleTick)
                let direction = (index % 2 == 0) ? 1.0 : -1.0
                let offset = direction * (tick.truncatingRemainder(dividingBy: 2) == 0 ? 15.0 : -15.0)
                return CGFloat((i - mid) * 45.0) + CGFloat(offset)
            case .collect:
                // 阶段3：回收 (回到中心)
                return CGFloat((i - mid) * 3.0)
            default:
                return 0
            }
            
        case .readyToSelect:
            // 选牌阶段：均匀分布 - 增加间距
            return CGFloat((i - mid) * 120.0)
            
        case .revealing(let id):
            if drawnTasks[index].id == id {
                return 0
            }
            return 0
            
        default:
            return 0
        }
    }
    
    private func getCardYOffset(index: Int) -> CGFloat {
        switch coordinator.phase {
        case .idle:
            return 500 // 从底部飞入
            
        case .shuffling:
            switch coordinator.shuffleStage {
            case .spread:
                // 弧形展开
                let mid = Double(drawnTasks.count - 1) / 2.0
                let dist = abs(Double(index) - mid)
                return CGFloat(dist * 15.0) // 增加弧形幅度
            case .interleave:
                return 0
            case .collect:
                return 0
            default:
                return 0
            }
            
        case .readyToSelect:
            return 0
            
        case .revealing(let id):
            if drawnTasks[index].id == id {
                return -60 // 选中卡牌上浮（增加幅度）
            }
            return 0
            
        default:
            return 0
        }
    }
    
    private func getCard3DRotation(index: Int) -> Angle {
        let count = drawnTasks.count
        let mid = Double(count - 1) / 2.0
        
        switch coordinator.phase {
        case .shuffling:
            switch coordinator.shuffleStage {
            case .spread:
                // 阶段1：3D旋转 ±15°
                return .degrees((Double(index) - mid) * 15.0)
            case .interleave:
                // 阶段2：微小3D晃动
                let tick = Double(coordinator.shuffleTick)
                let base = (Double(index) - mid) * 3.0
                let wobble = (index % 2 == 0 ? 1.0 : -1.0) * (tick.truncatingRemainder(dividingBy: 2) == 0 ? 3.0 : -3.0)
                return .degrees(base + wobble)
            case .collect:
                // 阶段3：回归
                return .degrees(0)
            default:
                return .zero
            }
            
        case .readyToSelect:
            // 选牌阶段：扇形3D展开
            return .degrees((Double(index) - mid) * 8.0)
            
        default:
            return .zero
        }
    }
    
    private func getCardScale(index: Int, isSelected: Bool, isOther: Bool) -> CGFloat {
        if isSelected {
            // 选中时放大 + 上浮效果（通过 scale 实现）
            return 1.2
        }
        if isOther {
            return 0.85 // 其他卡牌缩小
        }
        
        // 呼吸效果 (shuffling 阶段) - 增强版
        if case .shuffling = coordinator.phase {
            switch coordinator.shuffleStage {
            case .spread, .interleave:
                return 0.95
            case .collect:
                return 1.0
            default:
                return 1.0
            }
        }
        
        return 1.0
    }
}

// MARK: - Particle System (粒子效果系统)

struct ParticleSystem: View {
    @State private var particles: [Particle] = []
    @State private var isTriggered: Bool = false
    
    var body: some View {
        ZStack {
            ForEach(particles) { particle in
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .position(particle.position)
                    .opacity(particle.opacity)
                    .blur(radius: particle.blur)
            }
        }
        .onChange(of: isTriggered) { _, _ in
            if isTriggered {
                generateParticles()
            }
        }
    }
    
    /// 触发粒子效果
    func triggerParticles() {
        self.isTriggered = true
        // 重置状态以便下次触发
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isTriggered = false
        }
    }
    
    private func generateParticles() {
        // 生成魔法粒子
        for _ in 0..<30 {
            let particle = Particle(
                id: UUID(),
                position: CGPoint(x: 150, y: 200),
                color: [Color(hex: "F3E5AB"), Color(hex: "E6E6FA"), Color.white].randomElement()!,
                size: CGFloat.random(in: 4...12),
                opacity: 1.0,
                blur: CGFloat.random(in: 0...3),
                velocity: CGVector(
                    dx: CGFloat.random(in: -100...100),
                    dy: CGFloat.random(in: -150...0)
                )
            )
            particles.append(particle)
            
            // 动画移除粒子
            withAnimation(.easeOut(duration: 1.5)) {
                if let index = particles.firstIndex(where: { $0.id == particle.id }) {
                    particles[index].opacity = 0
                    particles[index].position.y -= 150
                }
            }
        }
        
        // 清理过期粒子
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            particles.removeAll()
        }
    }
}

struct Particle: Identifiable {
    let id: UUID
    var position: CGPoint
    let color: Color
    let size: CGFloat
    var opacity: Double
    let blur: CGFloat
    let velocity: CGVector
}

// MARK: - Geometric Background View

/// 几何背景视图
struct GeometricBackgroundView: View {
    var body: some View {
        ZStack {
            // 1. Mesh Gradient (iOS 18+ Style)
            if #available(iOS 18.0, *) {
                MeshGradient(
                    width: 3,
                    height: 3,
                    points: [
                        .init(0, 0), .init(0.5, 0), .init(1, 0),
                        .init(0, 0.5), .init(0.5, 0.5), .init(1, 0.5),
                        .init(0, 1), .init(0.5, 1), .init(1, 1)
                    ],
                    colors: [
                        Color(hex: "FDFCF8"), // Pearl White
                        Color(hex: "F3E5AB"), // Champagne Gold
                        Color(hex: "E6E6FA"), // Soft Lavender
                        Color(hex: "FDFCF8"),
                        Color(hex: "E6E6FA"),
                        Color(hex: "F3E5AB"),
                        Color(hex: "E6E6FA"),
                        Color(hex: "FDFCF8"),
                        Color(hex: "F3E5AB")
                    ]
                )
                .ignoresSafeArea()
            } else {
                // High-fidelity fallback
                ZStack {
                    Color(hex: "FDFCF8").ignoresSafeArea()
                    
                    RadialGradient(
                        colors: [Color(hex: "F3E5AB").opacity(0.6), .clear],
                        center: .topLeading,
                        startRadius: 100,
                        endRadius: 600
                    )
                    
                    RadialGradient(
                        colors: [Color(hex: "E6E6FA").opacity(0.5), .clear],
                        center: .bottomTrailing,
                        startRadius: 100,
                        endRadius: 500
                    )
                    
                    RadialGradient(
                        colors: [Color(hex: "F3E5AB").opacity(0.4), .clear],
                        center: .center,
                        startRadius: 50,
                        endRadius: 400
                    )
                }
                .ignoresSafeArea()
            }
            
            // 2. Stardust Texture (增强版 - 动态星光)
            Canvas { context, size in
                let starCount = 100
                for i in 0..<starCount {
                    let x = Double.random(in: 0...size.width)
                    let y = Double.random(in: 0...size.height)
                    let radius = Double.random(in: 0.5...2.0)
                    let opacity = Double.random(in: 0.3...0.9)
                    
                    let rect = CGRect(x: x, y: y, width: radius, height: radius)
                    context.opacity = opacity
                    context.fill(Path(ellipseIn: rect), with: .color(.white))
                    
                    // 添加星光闪烁效果（通过绘制十字光芒）
                    if i % 10 == 0 {
                        context.stroke(
                            Path { path in
                                path.move(to: CGPoint(x: x - 3, y: y))
                                path.addLine(to: CGPoint(x: x + 3, y: y))
                                path.move(to: CGPoint(x: x, y: y - 3))
                                path.addLine(to: CGPoint(x: x, y: y + 3))
                            },
                            with: .color(.white.opacity(opacity * 0.5))
                        )
                    }
                }
            }
            .opacity(0.4)
            .ignoresSafeArea()
        }
    }
}

// MARK: - Card Back View

/// 简单的卡背占位符 (用于初始状态)
private struct TarotCardBackView: View {
    var body: some View {
        CardBackView()
    }
}

// MARK: - Preview

#Preview {
    TarotDrawView()
        .environment(AppFlowController(modelContext: try! ModelContainer(for: UserProfile.self).mainContext))
}
