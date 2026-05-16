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

        withAnimation(.easeOut(duration: 0.3)) {
            phase = .shuffling
        }

        Task {
            // 阶段 1: 展开 (Spread) - 优雅扇形展开
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                shuffleStage = .spread
            }
            try? await Task.sleep(nanoseconds: 700_000_000)

            // 展开完成触感
            UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.4)

            // 阶段 2: 交错 (Interleave) - 快速切牌感
            shuffleStage = .interleave

            for i in 0..<5 {
                withAnimation(.easeInOut(duration: 0.12)) {
                    self.shuffleTick = i
                }
                let intensity = 0.3 + Double(i) * 0.12
                UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: intensity)
                try? await Task.sleep(nanoseconds: 120_000_000)
            }

            // 阶段 3: 回收 (Collect) - 聚拢准备
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                shuffleStage = .collect
                shuffleTick = 0
            }
            try? await Task.sleep(nanoseconds: 450_000_000)

            // 微停顿 - 营造"命运即将揭晓"的期待感
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.2)
            try? await Task.sleep(nanoseconds: 250_000_000)

            // 阶段 4: 最终展开到选牌状态
            let readyGenerator = UIImpactFeedbackGenerator(style: .medium)
            readyGenerator.impactOccurred(intensity: 0.5)

            withAnimation(.spring(response: 0.65, dampingFraction: 0.7)) {
                phase = .readyToSelect
                shuffleStage = .none
            }
        }
    }

    /// 用户选择卡牌
    func selectCard(_ id: UUID) {
        guard phase == .readyToSelect else { return }

        selectedCardID = id

        // 双触感：选中确认 + 命运锁定
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.6)
        }

        // 进入翻牌阶段 - 其他卡牌淡出，选中卡牌上浮放大
        withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) {
            phase = .revealing(id)
            otherCardsOpacity = 0.0
        }

        // 自动跳转到结果页
        Task {
            try? await Task.sleep(nanoseconds: 550_000_000)

            withAnimation(.easeInOut(duration: 0.25)) {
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
