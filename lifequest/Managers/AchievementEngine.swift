// MARK: - AchievementEngine.swift
import Foundation
import SwiftData
import SwiftUI

/// 成就系统核心引擎
/// 负责处理 XP 增长、等级提升检查和勋章解锁
/// 必须在主线程运行以确保 UI 和 Data 一致性
@MainActor
@Observable
final class AchievementEngine {
    
    // MARK: - Properties
    
    private var userProgress: UserProgress
    private let xpEngine = XPLevelEngine()
    
    // 状态通知 (用于触发 UI 动画)
    var showLevelUpAlert: Bool = false
    var newlyUnlockedBadge: AchievementBadge? = nil
    var showBadgeUnlockAlert: Bool = false
    
    // MARK: - Initialization
    
    init(userProgress: UserProgress) {
        self.userProgress = userProgress
    }
    
    // MARK: - Public Methods
    
    /// 授予 XP 并记录来源
    /// - Parameters:
    ///   - amount: XP 数量
    ///   - source: 来源描述 (如 "完成任务: 冥想")
    func grantXP(amount: Int, source: String) {
        // 1. 创建交易记录
        let transaction = XPTransaction(amount: amount, source: source)
        userProgress.transactions.append(transaction)
        
        // 2. 增加 XP
        let oldLevel = userProgress.currentLevel
        userProgress.totalXP += amount
        print("AchievementEngine: 获得 \(amount) XP, 总计: \(userProgress.totalXP)")
        
        // 3. 检查升级
        checkLevelUp(oldLevel: oldLevel)
    }
    
    /// 检查是否升级
    /// 通常在 grantXP 内部调用，也可手动调用
    func checkLevelUp(oldLevel: Int? = nil) {
        let currentXP = userProgress.totalXP
        let calculatedLevel = xpEngine.calculateLevel(from: currentXP)
        
        let actualOldLevel = oldLevel ?? userProgress.currentLevel
        
        if calculatedLevel > actualOldLevel {
            // 触发升级
            userProgress.currentLevel = calculatedLevel
            userProgress.lastLevelUpDate = Date()
            showLevelUpAlert = true
            print("AchievementEngine: 升级! Lv.\(actualOldLevel) -> Lv.\(calculatedLevel)")
            
            // 4. 检查勋章解锁 (仅在升级时检查)
            unlockBadgeIfNeeded()
        }
    }
    
    /// 检查并解锁勋章
    /// 规则：5, 10, 20, 30 级解锁
    func unlockBadgeIfNeeded() {
        let level = userProgress.currentLevel
        
        // 遍历所有勋章模板
        for template in AchievementBadge.allTemplates {
            if level >= template.levelRequirement {
                // 检查是否已拥有
                let hasBadge = userProgress.badges.contains { $0.levelRequirement == template.levelRequirement }
                
                if !hasBadge {
                    // 解锁新勋章
                    let badge = AchievementBadge(
                        name: template.name,
                        badgeDescription: template.description,
                        iconName: template.iconName,
                        levelRequirement: template.levelRequirement
                    )
                    userProgress.badges.append(badge)
                    
                    // 触发 UI
                    newlyUnlockedBadge = badge
                    showBadgeUnlockAlert = true
                    print("AchievementEngine: 解锁勋章 - \(template.name)")
                }
            }
        }
    }
    
    // MARK: - Helpers for View
    
    /// 更新绑定的进度对象 (当 View 层切换用户时)
    func updateProgress(_ newProgress: UserProgress) {
        self.userProgress = newProgress
    }
}
