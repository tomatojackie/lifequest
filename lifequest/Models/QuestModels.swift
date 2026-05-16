// MARK: - QuestModels.swift
import Foundation

// MARK: - 1. QuestCategory
enum QuestCategory: String, Codable, CaseIterable {
    case outdoor
    case culture
    case social
    case introspective
    case nightlife
    
    var iconName: String {
        switch self {
        case .outdoor: return "figure.hiking"
        case .culture: return "building.columns.fill"
        case .social: return "person.2.fill"
        case .introspective: return "brain.head.profile"
        case .nightlife: return "wineglass.fill"
        }
    }
}

// MARK: - 2. QuestTemplate
struct QuestTemplate: Identifiable, Codable, Hashable, TaskWeightable {
    let id: UUID
    let title: String
    let description: String
    let category: QuestCategory
    let baseXP: Int
    let difficulty: Int // 1-5
    let tags: [String]
    let baseWeight: Double // 默认 1.0
    let durationMinutes: Int // 任务预期时长（分钟）
    let sceneType: TaskSceneType // 任务场景类型
    
    // TaskWeightable requirement
    var isSocial: Bool {
        category == .social || tags.contains("social")
    }
    
    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        category: QuestCategory,
        baseXP: Int,
        difficulty: Int = 1,
        tags: [String] = [],
        baseWeight: Double = 1.0,
        durationMinutes: Int = 45,
        sceneType: TaskSceneType = .neutral
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.baseXP = baseXP
        self.difficulty = difficulty
        self.tags = tags
        self.baseWeight = baseWeight
        self.durationMinutes = durationMinutes
        self.sceneType = sceneType
    }
    
    // MARK: - Conversion to TarotTask
    
    /// 转换为 TarotTask (用于塔罗牌展示层)
    var asTarotTask: TarotTask {
        TarotTask(
            id: self.id,
            title: self.title,
            description: self.description,
            category: self.category,
            xp: self.baseXP,
            difficulty: self.difficulty,
            sceneType: self.sceneType,
            tarotSymbol: self.tarotSymbol,
            arcanaType: self.arcanaType,
            baseWeight: self.baseWeight,
            durationMinutes: self.durationMinutes
        )
    }
    
    /// 塔罗牌符号 (根据 category 推断)
    private var tarotSymbol: String {
        switch category {
        case .outdoor:
            return "The Sun"
        case .culture:
            return "The Hierophant"
        case .social:
            return "Three of Cups"
        case .introspective:
            return "The Hermit"
        case .nightlife:
            return "The Moon"
        }
    }
    
    /// 阿卡纳类型 (根据 difficulty 推断)
    private var arcanaType: ArcanaType {
        // 难度 >= 3 的为大阿卡纳
        return difficulty >= 3 ? .major : .minor
    }
}

// MARK: - 3. QuestTemplateRepository
struct QuestTemplateRepository {
    
    static let allTemplates: [QuestTemplate] = [
        // --- Outdoor (13) ---
        QuestTemplate(title: "晨间慢跑", description: "在清晨的微风中慢跑3公里。", category: .outdoor, baseXP: 50, tags: ["morning", "sport"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "公园野餐", description: "带上三明治，去附近的公园享受午餐。", category: .outdoor, baseXP: 40, tags: ["day", "relax"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "城市骑行", description: "骑共享单车探索一条从未走过的街道。", category: .outdoor, baseXP: 60, tags: ["explore"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "寻找日落", description: "找到一个视野开阔的地方观看日落。", category: .outdoor, baseXP: 30, tags: ["evening"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "赤脚触地", description: "在草地或沙滩上赤脚行走10分钟。", category: .outdoor, baseXP: 20, tags: ["nature"], durationMinutes: 10, sceneType: .outdoor),
        QuestTemplate(title: "拍摄云朵", description: "拍摄三张形状奇特的云朵照片。", category: .outdoor, baseXP: 25, tags: ["creative"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "夜间漫步", description: "晚饭后散步30分钟。", category: .outdoor, baseXP: 30, tags: ["night"], durationMinutes: 30, sceneType: .outdoor),
        QuestTemplate(title: "寻找昆虫", description: "观察并记录你发现的三种昆虫。", category: .outdoor, baseXP: 35, tags: ["nature"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "爬楼梯", description: "放弃电梯，爬楼梯回家或到办公室。", category: .outdoor, baseXP: 45, tags: ["sport"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "拥抱大树", description: "找到一棵古树，拥抱它一分钟。", category: .outdoor, baseXP: 20, tags: ["nature"], durationMinutes: 1, sceneType: .outdoor),
        QuestTemplate(title: "周末公园", description: "去公园散步，享受惬意的周末时光。", category: .outdoor, baseXP: 50, tags: ["weekend", "relax"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "遛狗", description: "带着你的狗狗（或云遛狗）去散步30分钟。", category: .outdoor, baseXP: 40, tags: ["pet", "walk"], durationMinutes: 30, sceneType: .outdoor),
        QuestTemplate(title: "轻松慢跑", description: "穿上跑鞋，进行一次3公里的轻松慢跑。", category: .outdoor, baseXP: 60, tags: ["sport", "health"], durationMinutes: 0, sceneType: .outdoor),

        // --- Culture (10) ---
        QuestTemplate(title: "参观博物馆", description: "去当地博物馆看一个特展。", category: .culture, baseXP: 80, tags: ["indoor", "learn"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "阅读一章", description: "阅读一本纸质书的一个章节。", category: .culture, baseXP: 30, tags: ["indoor", "quiet"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "欣赏画作", description: "在网上或画廊欣赏一幅名画，并思考其含义。", category: .culture, baseXP: 25, tags: ["art"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "观看纪录片", description: "观看一部关于自然或历史的纪录片。", category: .culture, baseXP: 50, tags: ["indoor", "learn"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "书写汉字", description: "用笔临摹或书写一首古诗。", category: .culture, baseXP: 35, tags: ["indoor"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "听古典乐", description: "完整聆听一首古典乐交响曲。", category: .culture, baseXP: 30, tags: ["music"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "探索书店", description: "走进一家书店，翻阅三本你平时不看的书。", category: .culture, baseXP: 40, tags: ["explore"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "学习历史", description: "搜索并了解你所在街道的历史。", category: .culture, baseXP: 30, tags: ["learn"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "观看话剧", description: "去剧场看一场话剧或演出。", category: .culture, baseXP: 100, tags: ["event"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "手工艺", description: "尝试折纸或做一个简单的手工艺品。", category: .culture, baseXP: 45, tags: ["create"], durationMinutes: 0, sceneType: .indoor),

        // --- Social (10) ---
        QuestTemplate(title: "赞美陌生人", description: "真诚地赞美一位陌生人的穿搭或行为。", category: .social, baseXP: 60, difficulty: 3, tags: ["brave"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "联系旧友", description: "给一位许久未见的朋友发消息或打电话。", category: .social, baseXP: 50, tags: ["connect"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "家庭聚餐", description: "和家人一起吃顿饭，不看手机。", category: .social, baseXP: 40, tags: ["family"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "分享食物", description: "与同事或邻居分享零食或水果。", category: .social, baseXP: 35, tags: ["share"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "倾听者", description: "认真倾听某人的烦恼，不急于给出建议。", category: .social, baseXP: 55, tags: ["empathy"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "参加聚会", description: "参加一个线下社交活动或派对。", category: .social, baseXP: 70, difficulty: 3, tags: ["event"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "感谢信", description: "给帮助过你的人写一张感谢卡。", category: .social, baseXP: 45, tags: ["gratitude"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "微笑挑战", description: "对三个路人微笑。", category: .social, baseXP: 40, difficulty: 2, tags: ["brave"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "社区志愿", description: "参与一次社区志愿服务或简单的公益。", category: .social, baseXP: 100, difficulty: 4, tags: ["volunteer"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "推荐好物", description: "向朋友推荐一部电影或一本书。", category: .social, baseXP: 20, tags: ["share"], durationMinutes: 0, sceneType: .neutral),

        // --- Introspective (10) ---
        QuestTemplate(title: "五分钟冥想", description: "专注于呼吸，进行五分钟冥想。", category: .introspective, baseXP: 30, tags: ["mind"], durationMinutes: 5, sceneType: .indoor),
        QuestTemplate(title: "书写日记", description: "记录今天发生的这三件好事。", category: .introspective, baseXP: 35, tags: ["journal"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "断网一小时", description: "关闭手机和网络，独处一小时。", category: .introspective, baseXP: 60, difficulty: 3, tags: ["detox"], durationMinutes: 60, sceneType: .indoor),
        QuestTemplate(title: "自我对话", description: "对着镜子里的自己说三句鼓励的话。", category: .introspective, baseXP: 25, tags: ["self-love"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "整理房间", description: "清理一个抽屉或角落，断舍离。", category: .introspective, baseXP: 40, tags: ["clean"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "回顾目标", description: "审视今年的目标，调整或确认。", category: .introspective, baseXP: 50, tags: ["plan"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "情绪记录", description: "觉察当下的情绪，并给它命名。", category: .introspective, baseXP: 30, tags: ["mind"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "感恩练习", description: "列出十个让你感到感恩的人或事。", category: .introspective, baseXP: 45, tags: ["gratitude"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "独处晚餐", description: "一个人专注地吃一顿饭，细嚼慢咽。", category: .introspective, baseXP: 40, tags: ["mind"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "梦境记录", description: "醒来后记录昨晚的梦境。", category: .introspective, baseXP: 20, tags: ["dream"], durationMinutes: 0, sceneType: .indoor),

        // --- Nightlife (10) ---
        QuestTemplate(title: "微醺时刻", description: "去酒吧或在家调制一杯鸡尾酒。", category: .nightlife, baseXP: 45, tags: ["night", "drink"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "深夜食堂", description: "去吃一顿夜宵，感受城市的烟火气。", category: .nightlife, baseXP: 40, tags: ["night", "food"], durationMinutes: 0, sceneType: .neutral),
        QuestTemplate(title: "仰望星空", description: "在户外寻找星星。", category: .nightlife, baseXP: 30, tags: ["night"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "夜间摄影", description: "拍摄一张城市的夜景。", category: .nightlife, baseXP: 50, tags: ["night", "creative"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "观看夜场电影", description: "去电影院看一场晚场电影。", category: .nightlife, baseXP: 60, tags: ["night", "movie"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "聆听爵士", description: "听一张爵士乐专辑，放松心情。", category: .nightlife, baseXP: 35, tags: ["night", "music"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "夜跑", description: "在路灯下慢跑3公里。", category: .nightlife, baseXP: 55, tags: ["night", "sport"], durationMinutes: 0, sceneType: .outdoor),
        QuestTemplate(title: "整理相册", description: "深夜整理手机相册，回顾美好回忆。", category: .nightlife, baseXP: 25, tags: ["night"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "烛光", description: "点燃一支香薰蜡烛，静静注视烛火。", category: .nightlife, baseXP: 30, tags: ["night", "relax"], durationMinutes: 0, sceneType: .indoor),
        QuestTemplate(title: "深夜阅读", description: "在床头灯下阅读直至困意来袭。", category: .nightlife, baseXP: 30, tags: ["night"], durationMinutes: 0, sceneType: .indoor)
    ]
}
