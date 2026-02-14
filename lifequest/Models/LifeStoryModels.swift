// MARK: - LifeStoryModels.swift
import SwiftData
import Foundation

@Model
final class LifeStoryRecord {
    @Attribute(.unique) var id: UUID
    var content: String
    var generatedAt: Date
    
    // 关联 UserProgress (可选，取决于是否需要绑定特定用户)
    // 鉴于 Cache 要求只保留最新一条，我们可能不需要复杂关联，但在多用户场景下建议关联
    // 这里为了简化，我们假设是一个本地单用户 App，或者通过 Query 过滤
    
    init(id: UUID = UUID(), content: String, generatedAt: Date = Date()) {
        self.id = id
        self.content = content
        self.generatedAt = generatedAt
    }
}
