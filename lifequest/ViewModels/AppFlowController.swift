// MARK: - AppFlowController.swift
import SwiftUI
import SwiftData

/// 应用流程控制器
/// 负责管理全局导航状态及页面流转
/// 必须在 MainActor 上运行以确保 UI 状态更新安全
@MainActor
@Observable
final class AppFlowController {
    
    // MARK: - Properties
    
    /// 当前应用阶段
    var currentPhase: AppPhase = .loading
    
    /// 主页当前选中的标签页 (0: Profile, 1: Quest)
    var selectedTab: Int = 0
    
    /// 最近一次抽取的塔罗任务 (用于 Result 页展示)
    var lastDrawnTarotTask: TarotTask?
    
    // MARK: - Initialization
    
    /// 初始化流程控制器
    /// - Parameter modelContext: SwiftData 上下文，用于查询用户状态
    init(modelContext: ModelContext) {
        checkUserStatus(context: modelContext)
    }

    // MARK: - State Management
    
    /// 检查用户状态并决定初始阶段
    private func checkUserStatus(context: ModelContext) {
        let descriptor = FetchDescriptor<UserProfile>()
        
        do {
            // 获取所有用户 (假设单用户模式，取第一个)
            // 按照创建时间倒序排列，取最新的
            var descriptor = descriptor
            descriptor.sortBy = [SortDescriptor(\.createdAt, order: .reverse)]
            
            let users = try context.fetch(descriptor)
            
            if let user = users.first {
                // 有用户
                if user.personalityType != nil {
                    // 有性格数据 -> 进入主游戏
                    self.currentPhase = .mainHub
                } else {
                    // 无性格数据 -> 进入性格测试
                    self.currentPhase = .personalitySelection
                }
            } else {
                // 无用户 -> 进入登录页
                self.currentPhase = .login
            }
        } catch {
            print("AppFlowController: Failed to fetch user profile - \(error)")
            // 出错时默认进入登录页
            self.currentPhase = .login
        }
    }
    
    // MARK: - Navigation Methods
    
    /// 跳转到登录页
    func goToLogin() {
        withAnimation {
            self.currentPhase = .login
        }
    }
    
    /// 跳转到性格选择页
    func goToPersonalitySelection() {
        withAnimation {
            self.currentPhase = .personalitySelection
        }
    }
    
    /// 跳转到主游戏中心
    /// - Parameter targetTab: 目标标签页索引 (默认 nil，保持当前状态)
    func goToMainHub(targetTab: Int? = nil) {
        withAnimation {
            self.currentPhase = .mainHub
            if let tab = targetTab {
                self.selectedTab = tab
            }
        }
    }
    
    /// 跳转到塔罗抽卡页
    func goToTarotDraw() {
        withAnimation {
            self.currentPhase = .tarotDraw
        }
    }
    
    /// 跳转到塔罗结果页
    func goToTarotResult() {
        withAnimation {
            self.currentPhase = .tarotResult
        }
    }
    
    /// 重置塔罗流程 (用于拒绝任务后重新抽取)
    func resetTarotFlow() {
        lastDrawnTarotTask = nil
        // 重新进入抽卡页
        withAnimation {
            self.currentPhase = .tarotDraw
        }
    }
}
