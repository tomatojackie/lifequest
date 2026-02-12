// MARK: - UserProfile.swift
import SwiftData
import Foundation

@Model
final class UserProfile {
    @Attribute(.unique) var id: UUID
    var appleUserId: String
    var nickname: String?
    var personalityType: String? // "coach" 或 "poet"
    var level: Int
    var xp: Int
    var createdAt: Date
    
    init(appleUserId: String, nickname: String? = nil, personalityType: String? = nil, level: Int = 1, xp: Int = 0, createdAt: Date = Date()) {
        self.id = UUID()
        self.appleUserId = appleUserId
        self.nickname = nickname
        self.personalityType = personalityType
        self.level = level
        self.xp = xp
        self.createdAt = createdAt
    }
    
    /// 判断是否首次登录（未完成性格选择即视为首次登录流程未结束）
    var isFirstLogin: Bool {
        return personalityType == nil
    }
}
