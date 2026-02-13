// MARK: - XPLevelEngine.swift
import Foundation

/// XP 等级计算引擎
/// 纯函数式实现，负责所有等级和 XP 相关的计算
struct XPLevelEngine {
    
    // MARK: - Public Methods
    
    /// 计算达到指定等级所需的总 XP
    /// 规则：升级到下一级所需 XP = 100 * 当前等级
    /// Level 1: 0 XP
    /// Level 2: 100 XP (1 -> 2 需要 100 * 1)
    /// Level 3: 300 XP (2 -> 3 需要 100 * 2)
    /// Level N: Sum(100 * i) for i in 1..<N
    /// 公式: 100 * (N * (N - 1)) / 2
    func requiredXP(for level: Int) -> Int {
        guard level > 1 else { return 0 }
        // 等差数列求和: 100 * (1 + 2 + ... + (level-1))
        let n = level - 1
        return 100 * n * (n + 1) / 2
    }
    
    /// 根据当前总 XP 计算等级
    /// 使用二分查找或数学公式逆推
    /// totalXP = 50 * n * (n + 1), where n = level - 1
    /// n^2 + n - (totalXP / 50) = 0
    /// n = (-1 + sqrt(1 + 4 * (totalXP / 50))) / 2
    /// level = n + 1
    func calculateLevel(from totalXP: Int) -> Int {
        guard totalXP >= 0 else { return 1 }
        
        // 数学解法
        // x = totalXP / 50
        // n^2 + n - x = 0
        // delta = 1 - 4 * 1 * (-x) = 1 + 4x
        // n = (-1 + sqrt(1 + 4x)) / 2
        
        let x = Double(totalXP) / 50.0
        let delta = 1.0 + 4.0 * x
        let n = (-1.0 + sqrt(delta)) / 2.0
        
        return Int(n) + 1
    }
    
    /// 计算当前等级升级还需多少 XP
    func remainingXP(currentXP: Int, level: Int) -> Int {
        let nextLevelXP = requiredXP(for: level + 1)
        return max(0, nextLevelXP - currentXP)
    }
    
    /// 计算当前等级的进度 (0.0 - 1.0)
    func levelProgress(currentXP: Int, level: Int) -> Double {
        let currentLevelBaseXP = requiredXP(for: level)
        let nextLevelBaseXP = requiredXP(for: level + 1)
        let range = Double(nextLevelBaseXP - currentLevelBaseXP)
        
        guard range > 0 else { return 1.0 }
        
        let progress = Double(currentXP - currentLevelBaseXP)
        return min(max(progress / range, 0.0), 1.0)
    }
}
