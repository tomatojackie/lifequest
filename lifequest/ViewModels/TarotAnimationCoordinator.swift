// MARK: - TarotAnimationCoordinator.swift
import SwiftUI
import Combine

/// 塔罗牌动画协调器
/// 管理抽卡流程的状态机
@MainActor
final class TarotAnimationCoordinator: ObservableObject {
    
    // MARK: - States
    
    enum Phase: Equatable {
        case idle              // 初始状态，等待开始
        case shuffling         // 洗牌动画 (包含入场)
        case readyToSelect     // 等待用户交互 (选牌)
        case revealing(UUID)   // 正在翻开某张牌 (关联选中的牌 ID)
        case completed         // 展示结果
    }
    
    // MARK: - Published Properties
    
    @Published var phase: Phase = .idle
    @Published var selectedCardID: UUID?
    @Published var otherCardsOpacity: Double = 1.0
    @Published var shuffleTick: Int = 0 // 用于驱动洗牌动画的刷新
    
    // MARK: - Methods
    
    /// 开始抽卡流程
    func startDrawing() {
        guard phase == .idle else { return }
        
        // 1. 进入洗牌 (包含入场)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            phase = .shuffling
        }
        
        // 2. 模拟洗牌动画 (多次震动)
        Task {
            // 震动 5 次
            for _ in 0..<5 {
                try? await Task.sleep(nanoseconds: 200_000_000) // 0.2s
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        self.shuffleTick += 1
                    }
                    // 轻微触感
                    let generator = UIImpactFeedbackGenerator(style: .soft)
                    generator.impactOccurred()
                }
            }
            
            // 等待最后一次动画完成
            try? await Task.sleep(nanoseconds: 200_000_000)
            
            await MainActor.run {
                // 触发 Haptic 提示准备就绪
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
                
                withAnimation(.spring()) {
                    phase = .readyToSelect
                    shuffleTick = 0 // 重置
                }
            }
        }
    }
    
    /// 用户选择卡牌
    func selectCard(_ id: UUID) {
        // 防止重复点击
        guard phase == .readyToSelect else { return }
        
        selectedCardID = id
        
        // 触发 Haptic
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
        
        // 进入翻牌阶段
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            phase = .revealing(id)
            otherCardsOpacity = 0.0
        }
        
        // 自动跳转到结果页
        Task {
            // 等待卡牌移动到中间的动画完成 (0.6s)
            try? await Task.sleep(nanoseconds: 600_000_000)
            
            // 跳转到结果页
            // 直接进入结果页的初始状态 (卡背)，由 ResultView 接管翻牌动画
            await MainActor.run {
                withAnimation {
                    phase = .completed
                }
            }
        }
    }
    
    /// 完成翻牌 (用户手动触发 - 返回选择状态)
    func returnToSelection() {
        if case .revealing = phase {
            withAnimation {
                phase = .readyToSelect
                selectedCardID = nil
                otherCardsOpacity = 1.0
            }
        }
    }
    
    /// 重置流程
    func reset() {
        withAnimation {
            phase = .idle
            selectedCardID = nil
            otherCardsOpacity = 1.0
        }
    }
}
