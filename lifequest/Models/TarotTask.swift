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
    let xp: Int
    let difficulty: Int
    let sceneType: TaskSceneType
    let tarotSymbol: String   // 如 "The Sun", "The Hermit"
    let arcanaType: ArcanaType
    let baseWeight: Double
    
    // TaskWeightable requirement
    var isSocial: Bool {
        // 根据场景或描述推断，或者未来显式添加字段
        // 这里假设 neutral 场景具有社交属性，或者描述包含 "Social"
        return sceneType == .neutral || title.contains("Social")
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
        xp: Int,
        difficulty: Int,
        sceneType: TaskSceneType,
        tarotSymbol: String,
        arcanaType: ArcanaType,
        baseWeight: Double = 1.0
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.xp = xp
        self.difficulty = difficulty
        self.sceneType = sceneType
        self.tarotSymbol = tarotSymbol
        self.arcanaType = arcanaType
        self.baseWeight = baseWeight
    }
    
    // MARK: - Mock Data
    
    static let mocks: [TarotTask] = [
        TarotTask(
            title: "Morning Run",
            description: "Run 5km in the morning sun to boost your vitality.",
            xp: 100,
            difficulty: 2,
            sceneType: .outdoor,
            tarotSymbol: "The Sun",
            arcanaType: .major,
            baseWeight: 1.0
        ),
        TarotTask(
            title: "Deep Reading",
            description: "Read a technical book for 1 hour in silence.",
            xp: 50,
            difficulty: 1,
            sceneType: .indoor,
            tarotSymbol: "The Hermit",
            arcanaType: .major,
            baseWeight: 1.0
        ),
        TarotTask(
            title: "Social Gathering",
            description: "Meet friends at a local cafe.",
            xp: 80,
            difficulty: 2,
            sceneType: .neutral,
            tarotSymbol: "Three of Cups",
            arcanaType: .minor,
            baseWeight: 1.0
        ),
        TarotTask(
            title: "Code Refactoring",
            description: "Clean up a legacy module.",
            xp: 150,
            difficulty: 3,
            sceneType: .indoor,
            tarotSymbol: "Eight of Pentacles",
            arcanaType: .minor,
            baseWeight: 1.0
        ),
        TarotTask(
            title: "Storm Chase",
            description: "Safely observe a storm (if safe).",
            xp: 200,
            difficulty: 4,
            sceneType: .outdoor,
            tarotSymbol: "The Tower",
            arcanaType: .major,
            baseWeight: 0.5
        )
    ]
}
