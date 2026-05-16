// MARK: - ContextQuestEngine.swift
import Foundation
import SwiftData
import CoreLocation
import WeatherKit

@MainActor
final class ContextQuestEngine {
    private let modelContext: ModelContext
    private let weatherFilterEngine = WeatherFilterEngine()
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    /// 生成每日任务 (修改：接入真实 ContextMonitor)
    /// - Parameter context: 环境上下文 (从 ContextMonitor.shared.currentContext 获取)
    func generateDailyQuests(context: EnvironmentContext) {
        // 1. 获取所有模板
        let templates = QuestTemplateRepository.allTemplates
        
        // 2. 使用 WeatherFilterEngine 计算权重 (替换 QuestWeightCalculator)
        let weightedTemplates = weatherFilterEngine.calculateWeights(for: templates, context: context)
        
        // 3. 随机抽取 3-5 个任务
        let selectedTemplates = selectMultiple(from: weightedTemplates, count: 3)
        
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
    
    /// 从 ContextMonitor 获取真实上下文
    func fetchRealContext() -> EnvironmentContext {
        return ContextMonitor.shared.currentContext
    }
    
    // MARK: - Private Methods
    
    /// 加权随机选择多个任务
    private func selectMultiple(from weightedTasks: [(task: QuestTemplate, weight: Double)], count: Int) -> [QuestTemplate] {
        var results: [QuestTemplate] = []
        var remainingTasks = weightedTasks
        
        for _ in 0..<min(count, weightedTasks.count) {
            guard let selected = weightedRandomSelection(from: remainingTasks) else { break }
            
            results.append(selected)
            remainingTasks.removeAll { $0.task.id == selected.id }
        }
        
        return results
    }
    
    /// 加权随机选择单个任务
    private func weightedRandomSelection(from weightedTasks: [(task: QuestTemplate, weight: Double)]) -> QuestTemplate? {
        guard !weightedTasks.isEmpty else { return nil }
        
        let totalWeight = weightedTasks.reduce(0) { $0 + $1.weight }
        guard totalWeight > 0 else { return weightedTasks.first?.task }
        
        let randomValue = Double.random(in: 0..<totalWeight)
        var currentWeight = 0.0
        
        for item in weightedTasks {
            currentWeight += item.weight
            if randomValue < currentWeight {
                return item.task
            }
        }
        
        return weightedTasks.last?.task
    }
}
