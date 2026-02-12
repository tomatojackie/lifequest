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
    
    // MARK: - Methods
    
    /// 开始抽卡流程
    func startDrawing() {
        guard phase == .idle else { return }
        
        // 1. 进入洗牌 (包含入场)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            phase = .shuffling
        }
        
        // 2. 延迟后进入交互
        Task {
            // 模拟洗牌时间
            try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5s
            
            await MainActor.run {
                // 触发 Haptic 提示准备就绪
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
                
                withAnimation(.spring()) {
                    phase = .readyToSelect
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
        
        // 延迟控制翻牌顺序 -> 完成
        Task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            await MainActor.run {
                withAnimation {
                    phase = .completed
                }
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
