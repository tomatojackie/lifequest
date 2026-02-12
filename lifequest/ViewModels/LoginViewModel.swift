// MARK: - LoginViewModel.swift
import Foundation
import AuthenticationServices
import SwiftData
import SwiftUI

/// 登录视图模型
/// 负责处理 Apple 登录逻辑及用户状态管理
@MainActor
@Observable
final class LoginViewModel {
    /// 错误信息提示
    var errorMessage: String = ""
    var isErrorPresented: Bool = false
    
    /// 导航目标枚举
    enum NavigationDestination: Hashable {
        case personalitySelection
        case mainGame
    }
    
    /// 当前导航路径
    var navigationPath = NavigationPath()
    
    /// 处理 Apple 登录结果
    /// - Parameters:
    ///   - result: Apple 登录授权结果
    ///   - modelContext: SwiftData 数据上下文
    func handleSignIn(result: Result<ASAuthorization, Error>, modelContext: ModelContext) {
        switch result {
        case .success(let authorization):
            guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                self.errorMessage = "无法获取 Apple ID 凭证"
                self.isErrorPresented = true
                return
            }
            
            let userIdentifier = appleIDCredential.user
            processUserLogin(userIdentifier: userIdentifier, context: modelContext)
            
        case .failure(let error):
            // 忽略用户取消操作的错误
            if (error as NSError).code == ASAuthorizationError.canceled.rawValue {
                return
            }
            self.errorMessage = "登录失败: \(error.localizedDescription)"
            self.isErrorPresented = true
        }
    }
    
    /// 模拟开发者登录（临时功能）
    /// 使用固定 ID "user_jackie_dev" 进行登录
    func simulateDeveloperLogin(modelContext: ModelContext) {
        let devUserIdentifier = "user_jackie_dev"
        processUserLogin(userIdentifier: devUserIdentifier, context: modelContext)
    }

    /// 处理用户登录逻辑：查询或创建用户
    private func processUserLogin(userIdentifier: String, context: ModelContext) {
        let descriptor = FetchDescriptor<UserProfile>(
            predicate: #Predicate { $0.appleUserId == userIdentifier }
        )
        
        do {
            let users = try context.fetch(descriptor)
            
            if let existingUser = users.first {
                // 用户已存在，根据状态跳转
                if existingUser.isFirstLogin {
                    navigationPath.append(NavigationDestination.personalitySelection)
                } else {
                    navigationPath.append(NavigationDestination.mainGame)
                }
            } else {
                // 新用户，创建并保存
                let newUser = UserProfile(appleUserId: userIdentifier)
                context.insert(newUser)
                try context.save() // 立即持久化
                
                // 新用户跳转到性格测试
                navigationPath.append(NavigationDestination.personalitySelection)
            }
        } catch {
            self.errorMessage = "数据库错误: \(error.localizedDescription)"
            self.isErrorPresented = true
        }
    }
}
