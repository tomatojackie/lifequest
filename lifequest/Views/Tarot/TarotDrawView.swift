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
    
    // 使用 ContextMonitor (单例)
    private var contextMonitor = ContextMonitor.shared
    
    // MARK: - State
    
    @Namespace private var animationNamespace
    @State private var drawnTasks: [TarotTask] = []
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            // 背景
            Color.black.ignoresSafeArea()
            
            // 环境光效
            RadialGradient(
                gradient: Gradient(colors: [Color.purple.opacity(0.2), Color.black]),
                center: .center,
                startRadius: 50,
                endRadius: 500
            )
            .ignoresSafeArea()
            
            VStack {
                // 顶部标题
                if coordinator.phase == .idle {
                    Text("Draw Your Fate")
                        .font(.system(size: 28, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .padding(.top, 50)
                } else if case .revealing = coordinator.phase {
                    Text("Fate Revealed")
                        .font(.system(size: 28, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .padding(.top, 50)
                }
                
                Spacer()
                
                // 卡牌区域
                ZStack {
                    if coordinator.phase == .idle {
                        // 初始状态：显示牌堆背面
                        TarotCardBackView()
                            .frame(width: 180, height: 300)
                            .shadow(color: .black.opacity(0.5), radius: 10, x: 0, y: 5)
                            .onTapGesture {
                                startDrawing()
                            }
                        
                        Text("Tap Deck to Draw")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.6))
                            .padding(.top, 320)
                    } else {
                        // 抽卡动画区域
                        cardsLayer
                    }
                }
                .frame(maxHeight: .infinity)
                
                Spacer()
                
                // 底部控制 (仅在翻牌后显示查看结果)
                if case .revealing = coordinator.phase {
                    Button("View Destiny") {
                        if let selectedID = coordinator.selectedCardID,
                           let task = drawnTasks.first(where: { $0.id == selectedID }) {
                            // 保存选中任务并跳转
                            flowController.lastDrawnTarotTask = task
                            flowController.goToTarotResult()
                        }
                    }
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundColor(.black)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .cornerRadius(30)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 50)
                }
            }
        }
        .onAppear {
            // 预加载卡组
            // 这里使用 Mock 数据，实际应从 TaskManager 获取
            deckEngine.loadDeck(TarotTask.mocks, context: contextMonitor.currentContext)
        }
    }
    
    // MARK: - Subviews
    
    private var cardsLayer: some View {
        HStack(spacing: -30) { // 负间距制造重叠感
            ForEach(Array(drawnTasks.enumerated()), id: \.element.id) { (index, task) in
                let isSelected = coordinator.selectedCardID == task.id
                let isRevealed = isSelected && isRevealingPhase
                let isOther = coordinator.selectedCardID != nil && !isSelected
                
                TarotCardView(
                    task: task,
                    isRevealed: isRevealed,
                    namespace: animationNamespace,
                    matchedGeometryID: "card_\(task.id)"
                )
                .frame(width: 180) // 卡牌宽度
                // 布局偏移逻辑
                .offset(y: getCardOffset(index: index))
                .rotationEffect(getCardRotation(index: index))
                .scaleEffect(isSelected ? 1.2 : (isOther ? 0.8 : 1.0))
                .opacity(isOther ? coordinator.otherCardsOpacity : 1.0)
                .zIndex(isSelected ? 100 : Double(index))
                .onTapGesture {
                    if coordinator.phase == .readyToSelect {
                        coordinator.selectCard(task.id)
                    }
                }
                .allowsHitTesting(coordinator.phase == .readyToSelect)
            }
        }
    }
    
    // MARK: - Helpers
    
    private var isRevealingPhase: Bool {
        if case .revealing = coordinator.phase { return true }
        return false
    }
    
    private func startDrawing() {
        // 1. 抽取 3 张卡
        let cards = deckEngine.draw(count: 3, context: contextMonitor.currentContext)
        self.drawnTasks = cards
        
        // 2. 开始动画流程
        coordinator.startDrawing()
    }
    
    /// 计算卡牌 Y 轴偏移 (模拟扇形或入场动画)
    private func getCardOffset(index: Int) -> CGFloat {
        switch coordinator.phase {
        case .idle: // 相当于 deckEntry
            return 500 // 从底部飞入
        case .shuffling:
            // 简单的抖动效果
            return CGFloat.random(in: -5...5)
        case .readyToSelect: // 相当于 interaction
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
    
    /// 计算卡牌旋转 (模拟扇形)
    private func getCardRotation(index: Int) -> Angle {
        guard coordinator.phase != .idle else { return .degrees(0) }
        
        // 3张牌：左(-10)，中(0)，右(10)
        let count = drawnTasks.count
        guard count > 1 else { return .degrees(0) }
        
        let mid = Double(count - 1) / 2.0
        let anglePerCard = 8.0 // 角度差
        
        let angle = (Double(index) - mid) * anglePerCard
        
        // 选中时归正
        if let selectedId = coordinator.selectedCardID, drawnTasks[index].id == selectedId {
            return .degrees(0)
        }
        
        return .degrees(angle)
    }
}

/// 简单的卡背占位符 (用于初始状态)
private struct TarotCardBackView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(
                LinearGradient(
                    colors: [Color(hex: "1A0B2E"), Color.purple.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .overlay(
                Image(systemName: "sparkles")
                    .font(.largeTitle)
                    .foregroundColor(.white.opacity(0.3))
            )
    }
}

// MARK: - Preview

#Preview {
    TarotDrawView()
        .environment(AppFlowController(modelContext: try! ModelContainer(for: UserProfile.self).mainContext))
}
