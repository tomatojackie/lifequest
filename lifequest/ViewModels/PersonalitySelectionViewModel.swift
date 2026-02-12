// MARK: - PersonalitySelectionViewModel.swift
import SwiftUI
import SwiftData

/// 性格选择视图模型
@MainActor
@Observable
final class PersonalitySelectionViewModel {
    /// 选中的性格类型
    var selectedPersonality: String?
    
    /// 错误信息
    var errorMessage: String = ""
    var isErrorPresented: Bool = false
    
    /// 导航到主游戏
    var navigateToMainGame: Bool = false
    
    /// 保存选择并进入游戏
    /// - Parameters:
    ///   - personality: 选中的性格 ("coach" 或 "poet")
    ///   - context: SwiftData 上下文
    ///   - appleUserId: 当前用户的 Apple ID（用于查找用户）
    func selectPersonality(_ personality: String, context: ModelContext, appleUserId: String?) {
        guard let userId = appleUserId else {
            self.errorMessage = "未找到用户信息"
            self.isErrorPresented = true
            return
        }
        
        self.selectedPersonality = personality
        
        // 查找当前用户并更新
        let descriptor = FetchDescriptor<UserProfile>(
            predicate: #Predicate { $0.appleUserId == userId }
        )
        
        do {
            let users = try context.fetch(descriptor)
            if let user = users.first {
                user.personalityType = personality
                try context.save()
                
                // 延迟跳转，让用户看到选中动画
                Task {
                    try? await Task.sleep(nanoseconds: 500_000_000) // 0.5秒
                    self.navigateToMainGame = true
                }
            } else {
                self.errorMessage = "用户数据不存在"
                self.isErrorPresented = true
            }
        } catch {
            self.errorMessage = "保存失败: \(error.localizedDescription)"
            self.isErrorPresented = true
        }
    }
}
