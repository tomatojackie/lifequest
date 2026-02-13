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
    
    /// 保存选择并进入游戏
    /// - Parameters:
    ///   - personality: 选中的性格 ("coach" 或 "poet")
    ///   - context: SwiftData 上下文
    ///   - appleUserId: 当前用户的 Apple ID（用于查找用户）
    /// - Returns: 是否成功保存
    func selectPersonality(_ personality: String, context: ModelContext, appleUserId: String?) async -> Bool {
        guard let userId = appleUserId else {
            self.errorMessage = "未找到用户信息"
            self.isErrorPresented = true
            return false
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
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5秒
                return true
            } else {
                self.errorMessage = "用户数据不存在"
                self.isErrorPresented = true
                return false
            }
        } catch {
            self.errorMessage = "保存失败: \(error.localizedDescription)"
            self.isErrorPresented = true
            return false
        }
    }
}
