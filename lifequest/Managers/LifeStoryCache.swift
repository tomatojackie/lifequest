// MARK: - LifeStoryCache.swift
import SwiftData
import Foundation

@MainActor
final class LifeStoryCache {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    /// 保存最新故事 (覆盖旧的或仅保留最新)
    /// - Parameter content: 故事内容
    func saveStory(_ content: String) {
        // 1. 获取现有记录
        let descriptor = FetchDescriptor<LifeStoryRecord>(sortBy: [SortDescriptor(\.generatedAt, order: .reverse)])
        
        do {
            let existingRecords = try modelContext.fetch(descriptor)
            
            // 2. 策略：保留最新的一条，删除其他的 (或者直接更新第一条)
            // 这里采用：删除所有旧的，插入新的，确保干净
            for record in existingRecords {
                modelContext.delete(record)
            }
            
            // 3. 插入新记录
            let newRecord = LifeStoryRecord(content: content, generatedAt: Date())
            modelContext.insert(newRecord)
            
            // 4. 保存
            // try modelContext.save() // SwiftData autosaves usually, but explicit can be safer
            
            print("LifeStoryCache: Story saved.")
        } catch {
            print("LifeStoryCache: Failed to save story - \(error)")
        }
    }
    
    /// 加载最新故事
    /// - Returns: 故事记录 (如果存在)
    func loadLatestStory() -> LifeStoryRecord? {
        var descriptor = FetchDescriptor<LifeStoryRecord>(sortBy: [SortDescriptor(\.generatedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        
        do {
            let records = try modelContext.fetch(descriptor)
            return records.first
        } catch {
            print("LifeStoryCache: Failed to load story - \(error)")
            return nil
        }
    }
}
