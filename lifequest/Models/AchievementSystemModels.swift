// MARK: - AchievementSystemModels.swift
import SwiftData
import Foundation

// MARK: - 1. ActiveTask

@Model
final class ActiveTask {
    @Attribute(.unique) var id: UUID
    var title: String
    var taskDescription: String
    var xpReward: Int
    var isCompleted: Bool
    var createdAt: Date
    var completedAt: Date?
    var sourceTarotTaskID: UUID? // 关联原始塔罗牌任务
    var categoryRaw: String? // 新增：任务分类 (对应 QuestCategory.rawValue)
    var recordingText: String? // 新增：用户记录内容（如里程、聚会信息等）
    
    // Timer Persistence
    var startedAt: Date? // 当前运行的计时开始时间（用于计算间隔）
    var firstStartedAt: Date? // 任务第一次开始的时间（用于记录）
    var duration: TimeInterval = 45 * 60 // 任务预期时长 (默认 45 * 60)
    var accumulatedTime: TimeInterval = 0 // 累积已用时间 (支持暂停)
    
    // Context at completion
    var completedLocation: String?
    var completedWeather: String?
    
    // Photos for task completion and execution
    var completionPhotos: [Data] = []
    var executionPhotos: [Data] = []
    
    // Audio recording for task completion
    var recordingAudioData: Data?
    
    // 关联 UserProgress (反向关系)
    var userProgress: UserProgress?
    
    init(
        id: UUID = UUID(),
        title: String,
        taskDescription: String,
        xpReward: Int,
        isCompleted: Bool = false,
        createdAt: Date = Date(),
        sourceTarotTaskID: UUID? = nil,
        categoryRaw: String? = nil,
        recordingText: String? = nil,
        recordingAudioData: Data? = nil,
        startedAt: Date? = nil,
        firstStartedAt: Date? = nil,
        duration: TimeInterval = 45 * 60,
        accumulatedTime: TimeInterval = 0,
        completedLocation: String? = nil,
        completedWeather: String? = nil,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.taskDescription = taskDescription
        self.xpReward = xpReward
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.sourceTarotTaskID = sourceTarotTaskID
        self.categoryRaw = categoryRaw
        self.recordingText = recordingText
        self.recordingAudioData = recordingAudioData
        self.startedAt = startedAt
        self.firstStartedAt = firstStartedAt
        self.duration = duration
        self.accumulatedTime = accumulatedTime
        self.completedLocation = completedLocation
        self.completedWeather = completedWeather
        self.completedAt = completedAt
    }
    
    // MARK: - Mocks
    
    static var mock: ActiveTask {
        ActiveTask(
            title: "晨间冥想",
            taskDescription: "在阳光下冥想15分钟，感受自然的能量。",
            xpReward: 50,
            sourceTarotTaskID: UUID()
        )
    }
}

// MARK: - 2. UserProgress

@Model
final class UserProgress {
    @Attribute(.unique) var id: UUID
    var totalXP: Int
    var currentLevel: Int
    var lastLevelUpDate: Date?
    
    // 关联关系
    @Relationship(deleteRule: .cascade, inverse: \ActiveTask.userProgress)
    var activeTasks: [ActiveTask] = []
    
    @Relationship(deleteRule: .cascade)
    var badges: [AchievementBadge] = []
    
    @Relationship(deleteRule: .cascade)
    var transactions: [XPTransaction] = []
    
    // 称号系统
    var activeTitle: PlayerTitle?
    
    @Relationship(deleteRule: .cascade)
    var unlockedTitles: [PlayerTitle] = []
    
    @Relationship(deleteRule: .cascade, inverse: \TitleHistoryRecord.userProgress)
    var titleHistory: [TitleHistoryRecord] = []
    
    @Relationship(deleteRule: .cascade, inverse: \MilestoneRecord.userProgress)
    var milestones: [MilestoneRecord] = []
    
    // 用户个性化信息
    var username: String = "Explorer"
    var userStyle: String = "避世诗人" // 默认为避世诗人
    @Attribute(.externalStorage) var avatarData: Data?
    
    // 状态信息
    var currentCity: String?
    var timePeriodOverrideRaw: String? // 对应 TimePeriod.rawValue
    
    // 每日限制
    var lastTarotRejectionDate: Date?
    
    // 用户偏好
    var preferences: [String] = []
    
    init(
        id: UUID = UUID(),
        totalXP: Int = 0,
        currentLevel: Int = 1,
        preferences: [String] = []
    ) {
        self.id = id
        self.totalXP = totalXP
        self.currentLevel = currentLevel
        self.preferences = preferences
    }
    
    // MARK: - Computed Properties
    
    var completedTasksCount: Int {
        activeTasks.filter { $0.isCompleted }.count
    }
    
    /// 下一级所需的总 XP (基于 XPLevelEngine 规则: 100 * level)
    /// 注意：这里只是简单的计算属性，实际逻辑应尽可能委托给 Engine
    /// 但为了方便 View 层直接绑定，这里提供快捷访问
    var progressToNextLevel: Double {
        // 这是一个简化的进度计算，实际可能需要更复杂的当前等级段进度
        // 这里假设 totalXP 是累积的
        // 修正：XPLevelEngine 的 requiredXP(for level) 通常指达到该等级所需的总 XP 或该等级升级所需的 XP
        // 根据 prompt: "每级所需 XP = 100 * level"
        
        // 我们将在 Engine 中详细定义，这里先留空或调用 Engine
        return 0.0 // Placeholder, logic in Engine
    }
    
    // MARK: - Mocks
    
    static var mock: UserProgress {
        let progress = UserProgress(totalXP: 150, currentLevel: 2)
        progress.activeTasks = [ActiveTask.mock]
        progress.badges = [AchievementBadge.mock]
        return progress
    }
}

// MARK: - 3. AchievementBadge

@Model
final class AchievementBadge {
    @Attribute(.unique) var id: UUID
    var name: String
    var badgeDescription: String
    var iconName: String
    var unlockedAt: Date
    var levelRequirement: Int
    
    init(
        id: UUID = UUID(),
        name: String,
        badgeDescription: String,
        iconName: String,
        unlockedAt: Date = Date(),
        levelRequirement: Int
    ) {
        self.id = id
        self.name = name
        self.badgeDescription = badgeDescription
        self.iconName = iconName
        self.unlockedAt = unlockedAt
        self.levelRequirement = levelRequirement
    }
    
    static var mock: AchievementBadge {
        AchievementBadge(
            name: "初出茅庐",
            badgeDescription: "达到等级 5",
            iconName: "medal.fill",
            levelRequirement: 5
        )
    }
}

// MARK: - Badge Templates
extension AchievementBadge {
    struct Template: Identifiable {
        let id = UUID()
        let name: String
        let description: String
        let iconName: String
        let levelRequirement: Int
    }

    static let allTemplates: [Template] = [
        Template(name: "初窥门径", description: "达到等级 5", iconName: "leaf.fill", levelRequirement: 5),
        Template(name: "渐入佳境", description: "达到等级 10", iconName: "flame.fill", levelRequirement: 10),
        Template(name: "炉火纯青", description: "达到等级 20", iconName: "star.fill", levelRequirement: 20),
        Template(name: "登峰造极", description: "达到等级 30", iconName: "crown.fill", levelRequirement: 30)
    ]
}

// MARK: - 4. XPTransaction

@Model
final class XPTransaction {
    @Attribute(.unique) var id: UUID
    var amount: Int
    var source: String
    var timestamp: Date
    
    init(
        id: UUID = UUID(),
        amount: Int,
        source: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.amount = amount
        self.source = source
        self.timestamp = timestamp
    }
    
    static var mock: XPTransaction {
        XPTransaction(amount: 50, source: "完成任务: 晨间冥想")
    }
}

// MARK: - 5. PlayerTitle

@Model
final class PlayerTitle {
    @Attribute(.unique) var id: UUID
    var name: String
    var rarityRaw: String // "common", "rare", "epic", "legendary"
    var isUnlocked: Bool
    var unlockedAt: Date?
    
    init(
        id: UUID = UUID(),
        name: String,
        rarity: TitleRarity,
        isUnlocked: Bool = false,
        unlockedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.rarityRaw = rarity.rawValue
        self.isUnlocked = isUnlocked
        self.unlockedAt = unlockedAt
    }
    
    var rarity: TitleRarity {
        get { TitleRarity(rawValue: rarityRaw) ?? .common }
        set { rarityRaw = newValue.rawValue }
    }
    
    enum TitleRarity: String, CaseIterable, Codable {
        case common
        case rare
        case epic
        case legendary
    }
    
    static var mock: PlayerTitle {
        PlayerTitle(name: "青铜探险者", rarity: .common, isUnlocked: true, unlockedAt: Date())
    }
}
