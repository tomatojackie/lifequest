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
    @State private var drawnTasks: [QuestTemplate] = []
    
    // 动画增强状态
    @State private var glowOpacity: Double = 0.0
    @State private var particleSystem: ParticleSystem = ParticleSystem()
    @State private var cardFlipRotation: Double = 0.0
    @State private var hoveredCardID: UUID?
    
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
                
                // 卡牌区域 - 使用 GeometryReader 动态布局，避免截断
                GeometryReader { geo in
                    ZStack(alignment: .center) {
                        if coordinator.phase == .idle {
                            idleDeckView(in: geo.size)
                        } else {
                            cardsLayer(in: geo.size)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onChange(of: coordinator.phase) { _, newPhase in
            if newPhase == .completed {
                navigateToResult()
            }
        }
        .onAppear {
            // 预加载卡组：使用 QuestTemplateRepository.allTemplates (统一任务池)
            deckEngine.loadDeck(QuestTemplateRepository.allTemplates, context: contextMonitor.currentContext)
        }
    }
    
    // MARK: - Idle Deck View (初始牌堆视图)

    private func idleDeckView(in size: CGSize) -> some View {
        let cardWidth = min(210, size.width * 0.52)
        let cardHeight = cardWidth / 0.6

        return VStack(spacing: 0) {
            Spacer()

            ZStack(alignment: .center) {
                // 牌堆背面（多层叠加效果）
                ForEach(0..<3) { index in
                    TarotCardBackView()
                        .frame(width: cardWidth, height: cardHeight)
                        .rotationEffect(.degrees(Double(index - 1) * 2))
                        .offset(x: CGFloat(index - 1) * 3, y: CGFloat(index - 1) * 2)
                        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                }

                // 主牌堆（可点击）
                TarotCardBackView()
                    .frame(width: cardWidth, height: cardHeight)
                    .shadow(color: Color(hex: "F3E5AB").opacity(glowOpacity), radius: 20, x: 0, y: 0)
                    .overlay(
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
                    .scaleEffect(glowOpacity == 0.6 ? 1.03 : 1.0)
                    .onTapGesture {
                        startDrawing()
                    }
                    .onAppear {
                        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                            glowOpacity = 0.6
                        }
                    }
            }
            .frame(maxWidth: .infinity)

            Text("Tap to Shuffle")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .tracking(1)
                .foregroundColor(Color.gray)
                .padding(.top, 24)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Subviews
    
    private func cardsLayer(in size: CGSize) -> some View {
        let layout = calculateCardLayout(in: size, cardCount: max(drawnTasks.count, 1))

        return ZStack(alignment: .center) {
            // 粒子效果层
            if case .shuffling = coordinator.phase {
                particleSystem
                    .frame(width: size.width, height: size.height)
                    .allowsHitTesting(false)
            }

            if case .revealing(let id) = coordinator.phase {
                ForEach(Array(drawnTasks.enumerated()), id: \.element.id) { (index, task) in
                    let isSelected = task.id == id

                    if isSelected {
                        TarotCardView(
                            task: task,
                            isRevealed: false,
                            namespace: animationNamespace,
                            matchedGeometryID: "card_\(task.id)"
                        )
                        .frame(width: layout.cardWidth * 1.2, height: layout.cardHeight * 1.2)
                        .scaleEffect(1.05)
                        .zIndex(100)
                        .shadow(
                            color: Color(hex: "F3E5AB").opacity(0.5),
                            radius: 25,
                            x: 0,
                            y: 10
                        )
                        .onTapGesture {
                            coordinator.returnToSelection()
                        }
                        .transition(
                            .asymmetric(
                                insertion: .scale(scale: 0.1).combined(with: .opacity),
                                removal: .scale(scale: 1.2).combined(with: .opacity)
                            )
                        )
                    }
                }
            } else {
                ForEach(Array(drawnTasks.enumerated()), id: \.element.id) { (index, task) in
                    let isSelected = coordinator.selectedCardID == task.id
                    let isOther = coordinator.selectedCardID != nil && !isSelected
                    let isHovered = hoveredCardID == task.id

                    TarotCardView(
                        task: task,
                        isRevealed: false,
                        namespace: animationNamespace,
                        matchedGeometryID: "card_\(task.id)"
                    )
                    .frame(width: layout.cardWidth, height: layout.cardHeight)
                    .offset(
                        x: getCardXOffset(index: index, layout: layout),
                        y: getCardYOffset(index: index, layout: layout, containerHeight: size.height)
                    )
                    .rotation3DEffect(
                        getCard3DRotation(index: index),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.3
                    )
                    .scaleEffect(getCardScale(index: index, isSelected: isSelected, isOther: isOther, isHovered: isHovered))
                    .opacity(isOther ? coordinator.otherCardsOpacity : 1.0)
                    .zIndex(Double(drawnTasks.count - index))
                    .overlay(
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
                            let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                            impactFeedback.impactOccurred()
                            coordinator.selectCard(task.id)
                        }
                    }
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                if coordinator.phase == .readyToSelect && !isSelected {
                                    hoveredCardID = task.id
                                }
                            }
                            .onEnded { _ in
                                hoveredCardID = nil
                            }
                    )
                    .allowsHitTesting(coordinator.phase == .readyToSelect)
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: coordinator.phase)
                    .animation(.spring(response: 0.25, dampingFraction: 0.7), value: hoveredCardID)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            // 将 QuestTemplate 转换为 TarotTask (用于展示层)
            flowController.lastDrawnTarotTask = task.asTarotTask
            flowController.goToTarotResult()
        }
    }

    // MARK: - Dynamic Card Layout

    /// 根据容器尺寸和卡片数量，计算合适的卡片宽度、间距和高度
    private func calculateCardLayout(in size: CGSize, cardCount: Int) -> (cardWidth: CGFloat, spacing: CGFloat, cardHeight: CGFloat, availableWidth: CGFloat) {
        let horizontalPadding: CGFloat = 16
        let availableWidth = max(size.width - horizontalPadding * 2, 120)
        let cardWidth = min(185, max(145, availableWidth * 0.42))
        let cardHeight = cardWidth / 0.6
        let totalCardWidth = cardWidth * CGFloat(max(cardCount, 1))

        let spacing: CGFloat
        if cardCount <= 1 {
            spacing = 0
        } else if totalCardWidth > availableWidth {
            // 允许牌之间有更多重叠，营造更紧凑的扇形效果
            let overlap = totalCardWidth - availableWidth + 20
            spacing = -overlap / CGFloat(cardCount - 1)
        } else {
            spacing = (availableWidth - totalCardWidth) / CGFloat(cardCount - 1)
        }

        return (cardWidth, spacing, cardHeight, availableWidth)
    }

    // MARK: - Animation Logic

    private func getCardXOffset(index: Int, layout: (cardWidth: CGFloat, spacing: CGFloat, cardHeight: CGFloat, availableWidth: CGFloat)) -> CGFloat {
        guard !drawnTasks.isEmpty else { return 0 }
        let mid = Double(drawnTasks.count - 1) / 2.0
        let i = Double(index)

        switch coordinator.phase {
        case .shuffling:
            switch coordinator.shuffleStage {
            case .spread:
                return CGFloat((i - mid) * layout.spacing * 0.5)
            case .interleave:
                let tick = Double(coordinator.shuffleTick)
                let direction = (index % 2 == 0) ? 1.0 : -1.0
                let wobble = direction * (tick.truncatingRemainder(dividingBy: 2) == 0 ? 12.0 : -12.0)
                return CGFloat((i - mid) * layout.spacing * 0.35) + CGFloat(wobble)
            case .collect:
                return CGFloat((i - mid) * layout.spacing * 0.06)
            default:
                return 0
            }

        case .readyToSelect:
            let count = drawnTasks.count
            let step = (layout.availableWidth - layout.cardWidth) / max(CGFloat(count - 1), 1)
            return CGFloat((i - mid) * Double(step))

        case .revealing(let id):
            if drawnTasks[index].id == id {
                return 0
            }
            return 0

        default:
            return 0
        }
    }

    private func getCardYOffset(index: Int, layout: (cardWidth: CGFloat, spacing: CGFloat, cardHeight: CGFloat, availableWidth: CGFloat), containerHeight: CGFloat) -> CGFloat {
        guard !drawnTasks.isEmpty else { return 0 }
        let mid = Double(drawnTasks.count - 1) / 2.0
        let dist = abs(Double(index) - mid)

        switch coordinator.phase {
        case .idle:
            return containerHeight * 0.45

        case .shuffling:
            switch coordinator.shuffleStage {
            case .spread:
                return CGFloat(dist * 14.0)
            case .interleave:
                return CGFloat(dist * 5.0) * (index % 2 == 0 ? 1 : -1)
            case .collect:
                return 0
            default:
                return 0
            }

        case .readyToSelect:
            let archOffset = CGFloat(dist * 12)
            return -containerHeight * 0.02 - archOffset

        case .revealing(let id):
            if drawnTasks[index].id == id {
                return -16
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
                return .degrees((Double(index) - mid) * 12.0)
            case .interleave:
                let tick = Double(coordinator.shuffleTick)
                let base = (Double(index) - mid) * 2.5
                let wobble = (index % 2 == 0 ? 1.0 : -1.0) * (tick.truncatingRemainder(dividingBy: 2) == 0 ? 2.5 : -2.5)
                return .degrees(base + wobble)
            case .collect:
                return .degrees(0)
            default:
                return .zero
            }

        case .readyToSelect:
            return .degrees((Double(index) - mid) * 15.0)

        default:
            return .zero
        }
    }

    private func getCardScale(index: Int, isSelected: Bool, isOther: Bool, isHovered: Bool = false) -> CGFloat {
        if isSelected {
            return 1.1
        }
        if isOther {
            return 0.85
        }
        if isHovered {
            return 1.04
        }

        if case .shuffling = coordinator.phase {
            switch coordinator.shuffleStage {
            case .spread, .interleave:
                return 0.97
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
