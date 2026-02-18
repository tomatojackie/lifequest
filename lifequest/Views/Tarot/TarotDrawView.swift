// MARK: - TarotDrawView.swift
import SwiftUI
import SwiftData

/// 塔罗牌抽取视图
/// 核心交互界面：抽牌、洗牌、翻牌
struct TarotDrawView: View {
    // MARK: - Dependencies
    
    @State private var deckEngine = TarotDeckEngine()
    @StateObject private var coordinator = TarotAnimationCoordinator()
    @Environment(AppFlowController.self) private var flowController
    @Environment(\.dismiss) private var dismiss
    
    // 使用 ContextMonitor (单例)
    private var contextMonitor = ContextMonitor.shared
    
    // MARK: - State
    
    @Namespace private var animationNamespace
    @State private var drawnTasks: [TarotTask] = []
    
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
                            .transition(.opacity)
                    } else if case .revealing = coordinator.phase {
                        Text("Fate Revealed")
                            .font(.system(size: 24, weight: .semibold, design: .serif))
                            .foregroundColor(Color(hex: "1C1C1E"))
                            .tracking(2)
                            .transition(.opacity)
                    }
                }
                .padding(.top, 60)
                
                Spacer()
                
                // 卡牌区域
                ZStack {
                    if coordinator.phase == .idle {
                        // 初始状态：显示牌堆背面
                        TarotCardBackView()
                            .frame(width: 180, height: 300)
                            // 叠加时微错位 2–4px, 轻微旋转 1–3°, 阴影柔和
                            .rotationEffect(.degrees(-2))
                            .offset(x: -3, y: -2)
                            .background(
                                TarotCardBackView()
                                    .frame(width: 180, height: 300)
                                    .rotationEffect(.degrees(1))
                                    .offset(x: 2, y: 3)
                                    .opacity(0.8)
                            )
                            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                            .onTapGesture {
                                startDrawing()
                            }
                        
                        Text("Tap to Shuffle")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .tracking(1)
                            .foregroundColor(Color.gray)
                            .padding(.top, 340)
                    } else {
                        // 抽卡动画区域
                        cardsLayer
                    }
                }
                .frame(maxHeight: .infinity)
                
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
    
    // MARK: - Subviews
    
    private var cardsLayer: some View {
        ZStack {
            if case .revealing(let id) = coordinator.phase {
                // 翻牌阶段：使用 ZStack 绝对定位确保居中
                ForEach(Array(drawnTasks.enumerated()), id: \.element.id) { (index, task) in
                    let isSelected = task.id == id
                    
                    if isSelected {
                        TarotCardView(
                            task: task,
                            isRevealed: false, // 保持背面，跳转到结果页再翻开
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
                        .transition(.scale)
                    }
                }
            } else {
                // 洗牌与选牌阶段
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
                        // 位置与旋转逻辑
                        .offset(x: getCardXOffset(index: index), y: getCardYOffset(index: index))
                        .rotationEffect(getCardRotation(index: index))
                        .scaleEffect(getCardScale(index: index, isSelected: isSelected, isOther: isOther))
                        .opacity(isOther ? coordinator.otherCardsOpacity : 1.0)
                        .zIndex(Double(index))
                        .onTapGesture {
                            if coordinator.phase == .readyToSelect {
                                coordinator.selectCard(task.id)
                            }
                        }
                        .allowsHitTesting(coordinator.phase == .readyToSelect)
                    }
                }
            }
        }
    }
    
    // MARK: - Helpers
    
    private var isRevealingPhase: Bool {
        if case .revealing = coordinator.phase { return true }
        return false
    }
    
    private func startDrawing() {
        let cards = deckEngine.draw(count: 3, context: contextMonitor.currentContext)
        self.drawnTasks = cards
        coordinator.startDrawing()
    }
    
    private func navigateToResult() {
        if let selectedID = coordinator.selectedCardID,
           let task = drawnTasks.first(where: { $0.id == selectedID }) {
            flowController.lastDrawnTarotTask = task
            flowController.goToTarotResult()
        }
    }
    
    // MARK: - Animation Logic
    
    private func getCardXOffset(index: Int) -> CGFloat {
        let count = drawnTasks.count
        let mid = Double(count - 1) / 2.0
        let i = Double(index)
        
        switch coordinator.phase {
        case .shuffling:
            switch coordinator.shuffleStage {
            case .spread:
                // 阶段1：展开 (左右展开)
                // 间距稍微大一点
                return CGFloat((i - mid) * 60.0)
            case .interleave:
                // 阶段2：交错 (卡牌交替移动)
                // 基于 shuffleTick 模拟左右穿插
                let tick = Double(coordinator.shuffleTick)
                let direction = (index % 2 == 0) ? 1.0 : -1.0
                let offset = direction * (tick.truncatingRemainder(dividingBy: 2) == 0 ? 10.0 : -10.0)
                // 保持基本展开，加上微小交错
                return CGFloat((i - mid) * 40.0) + CGFloat(offset)
            case .collect:
                // 阶段3：回收 (回到中心)
                // 几乎重叠，微小错位
                return CGFloat((i - mid) * 2.0)
            default:
                return 0
            }
            
        case .readyToSelect:
            // 选牌阶段：均匀分布
            return CGFloat((i - mid) * 110.0) // 间距 110
            
        case .revealing(let id):
             if drawnTasks[index].id == id {
                 // 选中卡牌居中
                 // 之前逻辑保留
                 return 0 // ZStack absolute center handles this mostly, but here for transition consistency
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
                return CGFloat(dist * 10.0)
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
                return -50 // 选中卡牌上浮
            }
            return 0
            
        default:
            return 0
        }
    }
    
    private func getCardRotation(index: Int) -> Angle {
        let count = drawnTasks.count
        let mid = Double(count - 1) / 2.0
        
        switch coordinator.phase {
        case .shuffling:
            switch coordinator.shuffleStage {
            case .spread:
                // 阶段1：旋转 ±8°
                return .degrees((Double(index) - mid) * 8.0)
            case .interleave:
                // 阶段2：微小晃动
                let tick = Double(coordinator.shuffleTick)
                let base = (Double(index) - mid) * 2.0
                let wobble = (index % 2 == 0 ? 1.0 : -1.0) * (tick.truncatingRemainder(dividingBy: 2) == 0 ? 2.0 : -2.0)
                return .degrees(base + wobble)
            case .collect:
                // 阶段3：微小随机旋转 (1-3度)
                // 使用 index 生成伪随机
                let random = Double((index * 7) % 5) - 2.0
                return .degrees(random)
            default:
                return .zero
            }
            
        case .readyToSelect:
            // 选牌阶段：扇形展开
            return .degrees((Double(index) - mid) * 5.0)
            
        default:
            return .zero
        }
    }
    
    private func getCardScale(index: Int, isSelected: Bool, isOther: Bool) -> CGFloat {
        if isSelected { return 1.1 }
        if isOther { return 0.9 }
        
        // 呼吸效果 (shuffling 阶段)
        // 1 -> 0.97 -> 1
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

/// 几何背景视图
struct GeometricBackgroundView: View {
    var body: some View {
        ZStack {
            // 1. Mesh Gradient (iOS 18+ Style)
            // Fallback or Simulation for compatibility if needed, but aiming for the requested look.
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
            
            // 2. Stardust Texture
            Canvas { context, size in
                let starCount = 80
                for _ in 0..<starCount {
                    let x = Double.random(in: 0...size.width)
                    let y = Double.random(in: 0...size.height)
                    let radius = Double.random(in: 0.5...1.5)
                    let opacity = Double.random(in: 0.3...0.8)
                    
                    let rect = CGRect(x: x, y: y, width: radius, height: radius)
                    context.opacity = opacity
                    context.fill(Path(ellipseIn: rect), with: .color(.white))
                }
            }
            .opacity(0.3) // Subtle dust
            .ignoresSafeArea()
        }
    }
}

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
