// MARK: - TitleEngine.swift
import Foundation
import SwiftData
import SwiftUI

/// 称号系统引擎
/// 负责管理称号的解锁、佩戴和查询
/// 必须在主线程运行以确保 UI 和 Data 一致性
@MainActor
@Observable
final class TitleEngine {
    
    // MARK: - Properties
    
    private var userProgress: UserProgress
    private var modelContext: ModelContext
    
    // 状态通知 (用于触发 UI 动画)
    var newlyUnlockedTitle: PlayerTitle? = nil
    var showTitleUnlockOverlay: Bool = false
    
    // MARK: - Initialization
    
    init(userProgress: UserProgress, modelContext: ModelContext) {
        self.userProgress = userProgress
        self.modelContext = modelContext
    }
    
    // MARK: - Public Methods
    
    /// 检查所有可解锁的称号
    /// 通常在 XP 增长、任务完成等事件后调用
    func checkUnlockableTitles() {
        checkLevelBasedTitles()
        checkTaskCountBasedTitles()
        checkConsistencyBasedTitles()
    }
    
    /// 解锁指定称号
    /// - Parameter titleName: 称号名称 (通常由内部规则决定)
    func unlock(title titleName: String, rarity: PlayerTitle.TitleRarity) {
        // 1. 检查是否已解锁
        if userProgress.unlockedTitles.contains(where: { $0.name == titleName }) {
            return
        }
        
        // 2. 创建新称号
        let newTitle = PlayerTitle(
            name: titleName,
            rarity: rarity,
            isUnlocked: true,
            unlockedAt: Date()
        )
        
        // 3. 保存到数据库
        modelContext.insert(newTitle)
        userProgress.unlockedTitles.append(newTitle)
        
        // 3.1 记录历史 (Unlock)
        recordTitleHistory(title: newTitle, action: "unlocked")
        
        // 3.2 记录里程碑
        recordMilestone(
            title: "获得新称号",
            description: "解锁了「\(titleName)」称号",
            category: "titleUnlock",
            icon: "trophy.circle.fill"
        )
        
        // 4. 触发 UI 通知
        newlyUnlockedTitle = newTitle
        showTitleUnlockOverlay = true
        
        print("TitleEngine: 解锁新称号 - \(titleName) (\(rarity.rawValue))")
        
        // 5. 如果当前没有佩戴称号，自动佩戴第一个解锁的称号
        if userProgress.activeTitle == nil {
            setActiveTitle(newTitle)
        }
    }
    
    /// 设置当前佩戴的称号
    func setActiveTitle(_ title: PlayerTitle) {
        guard title.isUnlocked else { return }
        
        // 如果已经是当前称号，不重复操作
        if let current = userProgress.activeTitle, current.id == title.id {
            return
        }
        
        userProgress.activeTitle = title
        
        // 记录历史 (Equip)
        // 注意：这里我们更新历史记录中的佩戴状态，或者插入一条新的佩戴记录
        // 简化起见，我们插入一条新记录表示“佩戴”事件，或者只在 Timeline 中高亮当前
        // 根据 Prompt 要求：自动创建 TitleHistoryRecord
        recordTitleHistory(title: title, action: "equipped")
        
        print("TitleEngine: 佩戴称号 - \(title.name)")
    }
    
    /// 获取当前佩戴的称号
    func currentActiveTitle() -> PlayerTitle? {
        return userProgress.activeTitle
    }
    
    // MARK: - Helper Methods
    
    private func recordTitleHistory(title: PlayerTitle, action: String) {
        // 检查是否重复 (对于 unlock，理论上外部已检查；对于 equip，允许重复佩戴记录但通常 timeline 只显示获得时间)
        // 根据 Prompt: "TitleHistoryRecord... 自动记录时间... 不重复写入"
        // 这里的"不重复写入"可能指不要对同一事件重复写。
        
        if action == "unlocked" {
            // 确保没有同名的解锁记录
            if userProgress.titleHistory.contains(where: { $0.titleName == title.name }) {
                return
            }
            
            let history = TitleHistoryRecord(
                titleName: title.name,
                rarityRaw: title.rarityRaw,
                unlockedAt: Date(),
                isEquipped: false
            )
            history.userProgress = userProgress
            modelContext.insert(history)
        }
        // 如果需要记录佩戴历史，可以在这里扩展。但在 Timeline 中通常只显示获得历史。
        // Prompt 说 "按时间倒序显示所有称号... 每条记录包含... 是否当前使用"
        // 这意味着 HistoryRecord 主要是"获得记录"，"是否当前使用"是一个动态状态或最后一次状态。
        // 所以我们主要在 Unlock 时写入 HistoryRecord。
    }
    
    private func recordMilestone(title: String, description: String, category: String, icon: String?) {
        let milestone = MilestoneRecord(
            title: title,
            milestoneDescription: description,
            category: category,
            timestamp: Date(),
            iconName: icon
        )
        milestone.userProgress = userProgress
        modelContext.insert(milestone)
    }
    
    // MARK: - Private Rules
    
    /// 检查基于等级的称号
    private func checkLevelBasedTitles() {
        let level = userProgress.currentLevel
        
        if level >= 5 { unlock(title: "青铜探险者", rarity: .common) }
        if level >= 10 { unlock(title: "白银觉醒者", rarity: .rare) }
        if level >= 20 { unlock(title: "黄金命运师", rarity: .legendary) }
        if level >= 30 { unlock(title: "星界旅人", rarity: .epic) }
    }
    
    /// 检查基于任务数量的称号
    private func checkTaskCountBasedTitles() {
        // 计算已完成的任务总数
        // 注意：这里假设 userProgress.activeTasks 包含所有历史任务 (未被删除)
        // 或者我们需要一个专门的统计字段。根据现有模型，activeTasks 是所有关联任务。
        let completedCount = userProgress.activeTasks.filter { $0.isCompleted }.count
        
        if completedCount >= 50 {
            unlock(title: "执行大师", rarity: .epic)
        }
    }
    
    /// 检查基于连续性的称号 (连续 7 天完成任务)
    private func checkConsistencyBasedTitles() {
        // 获取所有已完成任务的完成时间
        let completedDates = userProgress.activeTasks
            .filter { $0.isCompleted }
            .compactMap { $0.completedAt }
            .sorted()
        
        guard !completedDates.isEmpty else { return }
        
        // 检查连续天数
        let maxStreak = calculateMaxStreak(dates: completedDates)
        
        if maxStreak >= 7 {
            unlock(title: "命运自律者", rarity: .rare)
        }
    }
    
    /// 计算最大连续天数
    private func calculateMaxStreak(dates: [Date]) -> Int {
        guard !dates.isEmpty else { return 0 }
        
        var maxStreak = 1
        var currentStreak = 1
        
        // 规范化日期 (去除时间部分)
        let calendar = Calendar.current
        let uniqueDays = Set(dates.map { calendar.startOfDay(for: $0) }).sorted()
        
        guard uniqueDays.count > 1 else { return 1 }
        
        for i in 0..<(uniqueDays.count - 1) {
            let currentDay = uniqueDays[i]
            let nextDay = uniqueDays[i+1]
            
            if let diff = calendar.dateComponents([.day], from: currentDay, to: nextDay).day, diff == 1 {
                currentStreak += 1
            } else {
                maxStreak = max(maxStreak, currentStreak)
                currentStreak = 1
            }
        }
        
        return max(maxStreak, currentStreak)
    }
}
