// MARK: - LegacyProfileModels.swift
import SwiftData
import Foundation

// MARK: - 1. TitleHistoryRecord

@Model
final class TitleHistoryRecord {
    @Attribute(.unique) var id: UUID
    var titleName: String
    var rarityRaw: String
    var unlockedAt: Date
    var isEquipped: Bool // 记录当时是否佩戴（如果需要追踪历史佩戴情况）或者此字段可用于 Timeline 标记当前状态
    
    // 关联 UserProgress (如果需要，目前独立存储查询即可，或通过 UserProgress 关联)
    // 为了简化查询，这里添加关联
    var userProgress: UserProgress?
    
    init(
        id: UUID = UUID(),
        titleName: String,
        rarityRaw: String,
        unlockedAt: Date = Date(),
        isEquipped: Bool = false
    ) {
        self.id = id
        self.titleName = titleName
        self.rarityRaw = rarityRaw
        self.unlockedAt = unlockedAt
        self.isEquipped = isEquipped
    }
    
    static var mock: TitleHistoryRecord {
        TitleHistoryRecord(
            titleName: "青铜探险者",
            rarityRaw: "common",
            unlockedAt: Date(),
            isEquipped: true
        )
    }
}

// MARK: - 2. MilestoneRecord

@Model
final class MilestoneRecord {
    @Attribute(.unique) var id: UUID
    var title: String
    var milestoneDescription: String
    var category: String // "titleUnlock", "tarotMoment", "levelUp", etc.
    var timestamp: Date
    var iconName: String?
    
    var userProgress: UserProgress?
    
    init(
        id: UUID = UUID(),
        title: String,
        milestoneDescription: String,
        category: String,
        timestamp: Date = Date(),
        iconName: String? = nil
    ) {
        self.id = id
        self.title = title
        self.milestoneDescription = milestoneDescription
        self.category = category
        self.timestamp = timestamp
        self.iconName = iconName
    }
    
    static var mock: MilestoneRecord {
        MilestoneRecord(
            title: "解锁新称号",
            milestoneDescription: "获得「青铜探险者」称号",
            category: "titleUnlock",
            timestamp: Date(),
            iconName: "trophy.fill"
        )
    }
}
