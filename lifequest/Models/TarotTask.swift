// MARK: - TarotTask.swift
import Foundation

// 确保 TaskSceneType 可用 (在 WeatherFilterEngine.swift 中定义)

/// 阿卡纳类型
enum ArcanaType: String, Codable {
    case major // 大阿卡纳
    case minor // 小阿卡纳
}

/// 塔罗任务模型
/// 结合了 RPG 任务属性与塔罗牌神秘学属性
struct TarotTask: Identifiable, Hashable, TaskWeightable {
    let id: UUID
    let title: String
    let description: String
    let category: QuestCategory  // 任务分类
    let xp: Int
    let difficulty: Int
    let sceneType: TaskSceneType
    let tarotSymbol: String   // 如 "The Sun", "The Hermit"
    let arcanaType: ArcanaType
    let baseWeight: Double
    let durationMinutes: Int  // 任务预期时长（分钟）
    
    // TaskWeightable requirement
    var isSocial: Bool {
        category == .social
    }
    
    /// 难度标签
    var difficultyLabel: String {
        switch difficulty {
        case 1: return "EASY"
        case 2: return "NORMAL"
        case 3: return "HARD"
        case 4: return "EPIC"
        case 5: return "LEGENDARY"
        default: return "UNKNOWN"
        }
    }
    
    // MARK: - Initialization
    
    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        category: QuestCategory,
        xp: Int,
        difficulty: Int,
        sceneType: TaskSceneType,
        tarotSymbol: String,
        arcanaType: ArcanaType,
        baseWeight: Double = 1.0,
        durationMinutes: Int = 45
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.xp = xp
        self.difficulty = difficulty
        self.sceneType = sceneType
        self.tarotSymbol = tarotSymbol
        self.arcanaType = arcanaType
        self.baseWeight = baseWeight
        self.durationMinutes = durationMinutes
    }
    
    // MARK: - Mock Data
    
    static let mocks: [TarotTask] = [
        TarotTask(
            title: "Morning Run",
            description: "Run 5km in the morning sun to boost your vitality.",
            category: .outdoor,
            xp: 100,
            difficulty: 2,
            sceneType: .outdoor,
            tarotSymbol: "The Sun",
            arcanaType: .major,
            baseWeight: 1.0,
            durationMinutes: 45
        ),
        TarotTask(
            title: "Deep Reading",
            description: "Read a technical book for 1 hour in silence.",
            category: .culture,
            xp: 50,
            difficulty: 1,
            sceneType: .indoor,
            tarotSymbol: "The Hermit",
            arcanaType: .major,
            baseWeight: 1.0,
            durationMinutes: 60
        ),
        TarotTask(
            title: "Social Gathering",
            description: "Meet friends at a local cafe.",
            category: .social,
            xp: 80,
            difficulty: 2,
            sceneType: .neutral,
            tarotSymbol: "Three of Cups",
            arcanaType: .minor,
            baseWeight: 1.0,
            durationMinutes: 60
        ),
        TarotTask(
            title: "Music Immersion",
            description: "Listen to a full album without interruptions.",
            category: .culture,
            xp: 60,
            difficulty: 1,
            sceneType: .indoor,
            tarotSymbol: "The Star",
            arcanaType: .major,
            baseWeight: 1.0,
            durationMinutes: 45
        )
    ]
}
