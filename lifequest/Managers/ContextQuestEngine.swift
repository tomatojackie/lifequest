// MARK: - ContextQuestEngine.swift
import Foundation
import SwiftData
import CoreLocation
import WeatherKit

@MainActor
final class ContextQuestEngine {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    /// 生成每日任务
    /// - Parameter context: 环境快照
    func generateDailyQuests(context: ContextSnapshot) {
        // 1. 获取所有模板
        let templates = QuestTemplateRepository.allTemplates
        
        // 2. 计算权重
        let weightedTemplates = templates.map { template in
            (template, QuestWeightCalculator.calculate(template: template, context: context))
        }
        
        // 3. 随机抽取 3 个
        let selectedTemplates = WeightedRandomSelector.selectMultiple(from: weightedTemplates, count: 3)
        
        // 4. 转换为 ActiveTask 并保存
        // 先清除旧的"每日推荐" (可选逻辑，这里假设只是追加或刷新列表)
        // 实际应用中可能需要标记哪些是今日生成的
        
        for template in selectedTemplates {
            let task = ActiveTask(
                title: template.title,
                taskDescription: template.description,
                xpReward: template.baseXP,
                sourceTarotTaskID: nil,
                categoryRaw: template.category.rawValue,
                duration: TimeInterval(template.durationMinutes * 60)
            )
            // 这里可以扩展 ActiveTask 增加 category 字段，目前暂时没有
            // 如果需要显示图标，可能需要修改 ActiveTask 模型
            modelContext.insert(task)
        }
        
        print("ContextQuestEngine: Generated \(selectedTemplates.count) quests based on context.")
    }
    
    /// 获取当前环境快照 (模拟)
    func fetchCurrentContext() async -> ContextSnapshot {
        // 模拟数据获取
        // 真实场景：调用 LocationManager, WeatherService
        let hour = Calendar.current.component(.hour, from: Date())
        let isNight = hour < 6 || hour > 19
        
        return ContextSnapshot(
            date: Date(),
            isRaining: false, // Mock
            isNight: isNight,
            locationType: .residential // Mock
        )
    }
}
