// MARK: - TarotAnimationCoordinator.swift
import SwiftUI

/// 塔罗牌动画协调器
/// 管理抽卡流程的状态机
@Observable
@MainActor
final class TarotAnimationCoordinator {

    // MARK: - States

    enum Phase: Equatable {
        case idle              // 初始状态，等待开始
        case shuffling         // 洗牌动画 (包含入场)
        case readyToSelect     // 等待用户交互 (选牌)
        case revealing(UUID)   // 正在翻开某张牌 (关联选中的牌 ID)
        case completed         // 展示结果
    }

    enum ShuffleStage: Equatable {
        case none
        case spread
        case interleave
        case collect
    }

    // MARK: - Properties

    var phase: Phase = .idle
    var shuffleStage: ShuffleStage = .none
    var selectedCardID: UUID?
    var otherCardsOpacity: Double = 1.0
    var shuffleTick: Int = 0 // 用于驱动洗牌动画的刷新

    // MARK: - Methods

    /// 开始抽卡流程
    func startDrawing() {
        guard phase == .idle else { return }

        // 1. 进入洗牌模式
        withAnimation {
            phase = .shuffling
        }

        Task {
            // 阶段 1: 展开 (Spread)
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                shuffleStage = .spread
            }
            try? await Task.sleep(nanoseconds: 600_000_000) // 0.6s

            // 阶段 2: 交错 (Interleave)
            shuffleStage = .interleave

            // 模拟交错动作 (多次)
            for i in 0..<4 {
                withAnimation(.easeInOut(duration: 0.15)) {
                    self.shuffleTick = i
                }
                // 轻微触感
                let generator = UIImpactFeedbackGenerator(style: .soft)
                generator.impactOccurred(intensity: 0.6)

                try? await Task.sleep(nanoseconds: 150_000_000) // 0.15s
            }

            // 阶段 3: 回收 (Collect)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                shuffleStage = .collect
                shuffleTick = 0
            }
            try? await Task.sleep(nanoseconds: 400_000_000) // 0.4s

            // 准备就绪
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()

            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                phase = .readyToSelect
                shuffleStage = .none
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
            withAnimation {
                phase = .completed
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
