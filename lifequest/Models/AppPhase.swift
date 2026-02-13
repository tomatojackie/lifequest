// MARK: - AppPhase.swift
import Foundation

/// LIFE QUEST 应用生命周期阶段
/// 管理应用全局导航状态
enum AppPhase {
    case loading             // 加载中/启动检查
    case login               // 登录页
    case personalitySelection // 性格测试页
    case mainHub             // 主游戏中心
    case tarotDraw           // 塔罗抽卡
    case tarotResult         // 塔罗结果展示
}
