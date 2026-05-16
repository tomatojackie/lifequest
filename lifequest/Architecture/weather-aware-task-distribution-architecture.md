# 天气感知任务分发系统 - 架构设计文档

**文档版本**: v1.0  
**架构师**: 高见远 (software-architect)  
**日期**: 2025-01-18  
**对应 PRD**: 统一任务池 + 天气智能适配 + 概率均匀分布

---

## 1. 实现方案

### 1.1 核心设计决策

#### 决策1：统一数据类型（选择方案A）

**方案A**：扩展 `QuestTemplate` 使其符合 `TaskWeightable` 协议 ✅ **已选择**

**理由**：
1. **消除数据孤岛**：53个 QuestTemplate 是主要任务来源，TarotTask 仅是4个mock数据
2. **简化架构**：避免适配器模式带来的额外抽象层
3. **直接复用**：WeatherFilterEngine 已支持泛型 `<T: TaskWeightable>`，无需修改
4. **性能更优**：减少中间类型转换开销

**实施策略**：
- 为 `QuestTemplate` 添加 `sceneType: TaskSceneType` 字段
- 让 `QuestTemplate` 遵循 `TaskWeightable` 协议
- `TarotTask` 保留作为"塔罗牌展示层"的特殊类型（含 tarotSymbol 等字段）
- `TarotDeckEngine` 改为支持泛型或使用类型擦除

#### 决策2：sceneType 标注策略

采用 **规则推断 + 手动审核** 的混合策略：

**自动推断规则**：
```swift
// 基于 category 的初步推断
.outdoor → .outdoor (明确户外)
.indoor (新增分类，对应 culture/introspective 部分任务) → .indoor
.neutral (对应 social/nightlife 部分任务) → .neutral
```

**手动审核原则**：
- 阅读每个任务的 title 和 description
- 判断是否需要特殊天气条件
- 例如："仰望星空" → `.outdoor`，"深夜阅读" → `.indoor`

### 1.2 技术架构概览

```
┌─────────────────────────────────────────────────────────────┐
│                     Presentation Layer                       │
│  (TarotDrawView, QuestHomeView, TarotResultView)          │
└────────────────┬───────────────────────────────┬───────────┘
                 │                               │
                 ▼                               ▼
┌────────────────────────────┐    ┌────────────────────────────┐
│    TarotDeckEngine         │    │   ContextQuestEngine        │
│  (权重计算 + 抽取逻辑)     │    │   (每日任务生成引擎)        │
└────────────┬───────────────┘    └────────────┬───────────────┘
             │                                 │
             └────────────┬────────────────────┘
                          │
                          ▼
            ┌──────────────────────────┐
            │   WeatherFilterEngine    │
            │  (天气权重调整引擎)       │
            └────────────┬─────────────┘
                         │
                         ▼
            ┌──────────────────────────┐
            │     ContextMonitor        │
            │  (环境数据统一入口)        │
            └──────────────────────────┘
```

### 1.3 框架和库选择

| 框架/库 | 用途 | 理由 |
|---------|------|------|
| Swift 6 @Observable | 响应式状态管理 | 已在使用，支持 iOS 17+ |
| GameplayKit (GKRandomSource) | 确定性随机数 | 已在使用，保证可重复性 |
| WeatherKit | 真实天气数据 | 已接入 ContextMonitor |
| SwiftData | 数据持久化 | 已在使用 (ActiveTask) |
| Combine | 响应式编程 | 已在使用 (ContextMonitor 绑定) |

**无需引入新依赖**，所有能力已具备。

---

## 2. 文件列表及相对路径

### 2.1 需要修改的文件

| 文件路径 | 修改内容 | 优先级 |
|---------|---------|-------|
| `Models/QuestModels.swift` | 添加 `sceneType` 字段，遵循 `TaskWeightable` | P0 |
| `Models/TarotTask.swift` | 添加 `category: QuestCategory` 字段，统一数据源 | P0 |
| `Managers/TarotDeckEngine.swift` | 支持 `QuestTemplate` 作为输入，或改为泛型 | P0 |
| `Managers/WeatherFilterEngine.swift` | 扩展天气类型支持 (4→8+)，温度感知 | P1 |
| `Managers/ContextQuestEngine.swift` | 接入真实 ContextMonitor 数据，替换 mock | P0 |
| `Managers/ContextMonitor.swift` | 无需修改（已提供 `currentContext`） | - |
| `Views/Tarot/TarotDrawView.swift` | 调用新方法，传入 ContextMonitor.shared.currentContext | P0 |
| `Views/Tarot/TarotResultView.swift` | 展示 QuestTemplate 数据（而非 TarotTask） | P0 |

### 2.2 需要新增的文件

| 文件路径 | 内容 | 优先级 |
|---------|------|-------|
| `Managers/QuestTemplate+SceneType.swift` | 为53个模板提供 `sceneType` 推断逻辑（扩展） | P0 |
| `Managers/ProbabilityEqualizer.swift` | 概率均匀分布算法（最近抽取惩罚机制） | P1 |
| `Managers/WeatherCondition+Extensions.swift` | 扩展天气类型 (8+种)，温度感知算法 | P1 |

### 2.3 完整文件树

```
lifequest/
├── Models/
│   ├── QuestModels.swift (修改)
│   └── TarotTask.swift (修改)
├── Managers/
│   ├── TarotDeckEngine.swift (修改)
│   ├── WeatherFilterEngine.swift (修改)
│   ├── ContextQuestEngine.swift (修改)
│   ├── ContextMonitor.swift (无需修改)
│   ├── QuestTemplate+SceneType.swift (新增)
│   ├── ProbabilityEqualizer.swift (新增)
│   └── WeatherCondition+Extensions.swift (新增)
├── Views/
│   ├── Tarot/
│   │   ├── TarotDrawView.swift (修改)
│   │   └── TarotResultView.swift (修改)
│   └── Main/
│       └── QuestHomeView.swift (可能需修改)
└── Architecture/
    └── weather-aware-task-distribution-architecture.md (本文档)
```

---

## 3. 数据结构和接口

### 3.1 类图 (Mermaid)

```mermaid
classDiagram
    %% 协议
    class TaskWeightable {
        <<protocol>>
        +sceneType: TaskSceneType
        +isSocial: Bool
    }
    
    %% 枚举
    class TaskSceneType {
        <<enum>>
        +indoor
        +outdoor
        +neutral
    }
    
    class QuestCategory {
        <<enum>>
        +outdoor
        +culture
        +social
        +introspective
        +nightlife
    }
    
    class WeatherCondition {
        <<enum>>
        +unknown
        +sunny
        +cloudy
        +rainy
        +heavyRain
        +storm
        +snow
        +fog
        +windy
    }
    
    %% 数据模型
    class QuestTemplate {
        +id: UUID
        +title: String
        +description: String
        +category: QuestCategory
        +sceneType: TaskSceneType
        +baseXP: Int
        +difficulty: Int
        +tags: [String]
        +baseWeight: Double
        +durationMinutes: Int
        +isSocial: Bool
    }
    QuestTemplate ..|> TaskWeightable : 遵循
    
    class TarotTask {
        +id: UUID
        +title: String
        +description: String
        +xp: Int
        +difficulty: Int
        +sceneType: TaskSceneType
        +tarotSymbol: String
        +arcanaType: ArcanaType
        +baseWeight: Double
        +durationMinutes: Int
        +isSocial: Bool
        +category: QuestCategory
    }
    TarotTask ..|> TaskWeightable : 遵循
    
    class QuestTemplateRepository {
        +allTemplates: [QuestTemplate] static
    }
    
    %% 引擎/服务
    class WeatherFilterEngine {
        -rules: [WeightRule]
        +calculateWeights(for: [T], context: EnvironmentContext): [(T, Double)]
        +weightedRandomSelection(from: [(TaskItem, Double)]): TaskItem?
    }
    
    class TarotDeckEngine {
        -deck: [QuestTemplate]
        -drawnCards: [QuestTemplate]
        -randomSource: GKRandomSource
        -weatherFilterEngine: WeatherFilterEngine
        +loadDeck(_: [QuestTemplate], context: EnvironmentContext)
        +draw(count: Int, context: EnvironmentContext): [QuestTemplate]
        +shuffle()
        +resetDeck()
    }
    
    class ContextQuestEngine {
        -modelContext: ModelContext
        +generateDailyQuests(context: EnvironmentContext)
    }
    
    class ContextMonitor {
        +shared: ContextMonitor static
        +currentContext: EnvironmentContext
        +startMonitoring()
        +refresh(force: Bool) async
    }
    
    class ProbabilityEqualizer {
        -recentDrawHistory: [UUID: Date]
        +applyPenalty(for: [UUID], to: [(T, Double)]) [(T, Double)]
    }
    
    %% 环境上下文
    class EnvironmentContext {
        +city: String
        +semanticLocationType: LocationSemanticType
        +weatherCondition: WeatherCondition
        +temperature: Double
        +isDaylight: Bool
        +environmentTags: [String]
    }
    
    %% 关系
    WeatherFilterEngine --> TaskWeightable : 处理
    TarotDeckEngine --> WeatherFilterEngine : 使用
    TarotDeckEngine --> QuestTemplate : 管理
    ContextQuestEngine --> QuestTemplateRepository : 读取
    ContextQuestEngine --> WeatherFilterEngine : 使用
    ContextMonitor --> EnvironmentContext : 生成
    TarotDeckEngine --> ContextMonitor : 读取上下文
    ProbabilityEqualizer --> QuestTemplate : 调整权重
```

### 3.2 关键接口定义

#### QuestTemplate 扩展 (修改)

```swift
// 在 QuestModels.swift 中修改
struct QuestTemplate: Identifiable, Codable, Hashable, TaskWeightable {
    let id: UUID
    let title: String
    let description: String
    let category: QuestCategory
    let baseXP: Int
    let difficulty: Int
    let tags: [String]
    let baseWeight: Double
    let durationMinutes: Int
    
    // 新增字段
    let sceneType: TaskSceneType
    
    // TaskWeightable 协议要求
    var isSocial: Bool {
        // 根据 category 或 tags 推断
        return category == .social || tags.contains("social")
    }
    
    // 初始化方法需要添加 sceneType
    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        category: QuestCategory,
        sceneType: TaskSceneType, // 新增参数
        baseXP: Int,
        difficulty: Int = 1,
        tags: [String] = [],
        baseWeight: Double = 1.0,
        durationMinutes: Int = 45
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.sceneType = sceneType
        self.baseXP = baseXP
        self.difficulty = difficulty
        self.tags = tags
        self.baseWeight = baseWeight
        self.durationMinutes = durationMinutes
    }
}
```

#### TarotDeckEngine 修改

```swift
// 修改后支持 QuestTemplate
@Observable
final class TarotDeckEngine {
    // 修改点：从 [TarotTask] 改为 [QuestTemplate]
    private(set) var deck: [QuestTemplate] = []
    private(set) var drawnCards: [QuestTemplate] = []
    
    private let randomSource: GKRandomSource
    private let weatherFilterEngine = WeatherFilterEngine()
    private let probabilityEqualizer = ProbabilityEqualizer() // 新增
    
    // 修改点：接受 QuestTemplate 数组
    func loadDeck(_ templates: [QuestTemplate], context: EnvironmentContext) {
        // 1. 计算权重 (使用 WeatherFilterEngine)
        let weighted = weatherFilterEngine.calculateWeights(
            for: templates,
            context: context
        )
        
        // 2. 应用概率均匀分布 (P1 功能，可选)
        let equalized = probabilityEqualizer.applyPenalty(
            for: drawnCards.map { $0.id },
            to: weighted
        )
        
        // 3. 保存带权重的任务列表
        self.deck = templates
        self.drawnCards = []
        
        // 4. 洗牌
        shuffle()
    }
    
    // 修改点：返回 QuestTemplate
    func draw(count: Int, context: EnvironmentContext) -> [QuestTemplate] {
        // ... 实现逻辑类似，但使用 QuestTemplate
    }
}
```

---

## 4. 程序调用流程

### 4.1 核心流程：用户抽牌 → 获取天气 → 计算权重 → 返回任务

```mermaid
sequenceDiagram
    actor User
    participant TDV as TarotDrawView
    participant TDE as TarotDeckEngine
    participant CM as ContextMonitor
    participant WFE as WeatherFilterEngine
    participant PE as ProbabilityEqualizer
    participant QTR as QuestTemplateRepository
    
    User->>TDV: 点击"抽牌"按钮
    TDV->>CM: 获取 currentContext
    CM-->>TDV: 返回 EnvironmentContext
    
    TDV->>TDE: loadDeck(allTemplates, context)
    TDE->>QTR: 读取 allTemplates (53个)
    QTR-->>TDE: 返回 [QuestTemplate]
    
    TDE->>WFE: calculateWeights(templates, context)
    WFE->>WFE: 应用天气规则 (雨天降低户外权重)
    WFE->>WFE: 应用时间规则 (夜间降低户外权重)
    WFE->>WFE: 应用地点规则 (商场提升社交权重)
    WFE-->>TDE: 返回 [(QuestTemplate, weight)]
    
    TDE->>PE: applyPenalty(drawnIDs, weightedTasks)
    PE->>PE: 降低最近抽取任务的权重
    PE-->>TDE: 返回调整后的 [(QuestTemplate, weight)]
    
    TDE->>TDE: shuffle() 洗牌
    TDE-->>TDV: 牌库加载完成
    
    User->>TDV: 确认抽取 (如抽取3张)
    TDV->>TDE: draw(count: 3, context: context)
    TDE->>TDE: weightedRandomSelection(weightedTasks)
    TDE-->>TDV: 返回 [QuestTemplate] (3个)
    
    TDV->>TDV: 展示动画 (TarotCardView)
    TDV->>User: 展示抽取结果 (TarotResultView)
```

### 4.2 辅助流程：每日任务生成 (ContextQuestEngine)

```mermaid
sequenceDiagram
    participant CQE as ContextQuestEngine
    participant CM as ContextMonitor
    participant WFE as WeatherFilterEngine
    participant QTR as QuestTemplateRepository
    participant DB as SwiftData (ModelContext)
    
    CQE->>CM: 获取 currentContext
    CM-->>CQE: 返回 EnvironmentContext
    
    CQE->>QTR: 读取 allTemplates
    QTR-->>CQE: 返回 [QuestTemplate]
    
    CQE->>WFE: calculateWeights(templates, context)
    WFE-->>CQE: 返回带权重的任务
    
    CQE->>CQE: 随机选择 3-5 个任务
    
    loop 每个选中的模板
        CQE->>DB: insert(ActiveTask)
    end
    
    CQE-->>View: 返回生成成功
```

---

## 5. 任务列表 (有序、含依赖关系)

### 5.1 依赖包列表

无需新增第三方依赖，使用系统框架：

```
# 已有依赖 (无需安装)
- Swift 6 @Observable (iOS 17+)
- GameplayKit (GKRandomSource)
- WeatherKit (iOS 17+)
- SwiftData (iOS 17+)
- Combine (reactive programming)
```

### 5.2 任务分解 (按依赖顺序排列)

#### T01: 项目基础设施 + 类型定义扩展 ⚠️ **必须是第一个任务**

**依赖**: 无  
**优先级**: P0  
**涉及文件**:
- `Package.swift` (如有多目标配置)
- `Models/QuestModels.swift` (添加 sceneType 字段)
- `Models/TarotTask.swift` (添加 category 字段)
- `Managers/WeatherFilterEngine.swift` (扩展 WeatherCondition 支持8+种)

**具体内容**:
1. 修改 `QuestTemplate` 结构体，添加 `sceneType: TaskSceneType` 字段
2. 让 `QuestTemplate` 遵循 `TaskWeightable` 协议
3. 修改 `TarotTask`，添加 `category: QuestCategory` 字段以统一数据模型
4. 扩展 `WeatherCondition` 枚举，从4种增加到8+种（sunny/cloudy/rainy/heavyRain/storm/snow/fog/windy）
5. 更新所有初始化方法

---

#### T02: 场景类型标注 + 数据层

**依赖**: T01  
**优先级**: P0  
**涉及文件**:
- `Models/QuestModels.swift` (为53个模板标注 sceneType)
- `Managers/QuestTemplate+SceneType.swift` (新增：sceneType 推断逻辑)
- `Repositories/QuestTemplateRepository.swift` (如需要，调整数据源)

**具体内容**:
1. 为53个 QuestTemplate 逐个标注 `sceneType`:
   - 基于 `category` 和 `title`/`description` 进行判断
   - 示例：
     - "晨间慢跑" (category: .outdoor) → `.outdoor`
     - "阅读一章" (category: .culture) → `.indoor`
     - "联系旧友" (category: .social) → `.neutral`
2. 创建 `QuestTemplate+SceneType.swift` 扩展文件，提供辅助推断方法：
   ```swift
   extension QuestTemplate {
       static func inferSceneType(from category: QuestCategory, tags: [String]) -> TaskSceneType {
           // 规则逻辑
       }
   }
   ```
3. 更新 `QuestTemplateRepository.allTemplates` 数组，为每个模板传入 `sceneType`

---

#### T03: 核心组件 - 天气权重引擎扩展

**依赖**: T01  
**优先级**: P0  
**涉及文件**:
- `Managers/WeatherFilterEngine.swift` (修改权重规则)
- `Managers/WeatherCondition+Extensions.swift` (新增：温度感知)

**具体内容**:
1. 扩展 `WeatherFilterEngine` 的 `rules` 数组，支持新增的天气类型：
   - 雪天 (snow)：户外任务权重 0.4
   - 雾天 (fog)：户外任务权重 0.6，谨慎驾驶相关任务权重 1.2
   - 大风 (windy)：户外任务权重 0.7
2. 新增温度感知规则：
   ```swift
   // 极端温度降低户外任务权重
   WeightRule(
       condition: { $0.temperature > 35 || $0.temperature < 0 },
       multiplier: 0.5,
       targetScene: .outdoor,
       isSocialOnly: false
   )
   ```
3. 创建 `WeatherCondition+Extensions.swift`，添加辅助方法：
   - `isPrecipitating: Bool` (判断是否降雨/降雪)
   - `comfortLevel: TemperatureComfort` (温度舒适度分级)

---

#### T04: 核心组件 - 塔罗牌引擎重构 + 视图集成

**依赖**: T02, T03  
**优先级**: P0  
**涉及文件**:
- `Managers/TarotDeckEngine.swift` (改为支持 QuestTemplate)
- `Views/Tarot/TarotDrawView.swift` (修改调用方法)
- `Views/Tarot/TarotResultView.swift` (展示 QuestTemplate)
- `Views/Tarot/TarotCardView.swift` (适配 QuestTemplate)

**具体内容**:
1. 修改 `TarotDeckEngine`:
   - 将 `deck: [TarotTask]` 改为 `deck: [QuestTemplate]`
   - 修改 `loadDeck(_:context:)` 方法签名
   - 修改 `draw(count:context:)` 返回类型
2. 修改视图层:
   - `TarotDrawView`: 调用 `TarotDeckEngine.loadDeck(QuestTemplateRepository.allTemplates, context:)`
   - `TarotResultView`: 接受 `[QuestTemplate]` 而非 `[TarotTask]`
   - `TarotCardView`: 展示 `QuestTemplate` 数据 (title, description, category.iconName)

---

#### T05: 辅助组件 + 概率均匀分布 (P1)

**依赖**: T03, T04  
**优先级**: P1  
**涉及文件**:
- `Managers/ProbabilityEqualizer.swift` (新增)
- `Managers/ContextQuestEngine.swift` (接入真实 ContextMonitor)
- `Views/Tarot/TarotAnimationCoordinator.swift` (如需要适配)

**具体内容**:
1. 创建 `ProbabilityEqualizer` 类：
   ```swift
   class ProbabilityEqualizer {
       private var recentDrawHistory: [UUID: Date] = [:]
       private let penaltyDuration: TimeInterval = 3600 // 1小时内抽取过的任务降低权重
       
       func applyPenalty<T: TaskWeightable>(for drawnIDs: [UUID], to weightedTasks: [(T, Double)]) -> [(T, Double)] {
           // 降低最近抽取过的任务权重
       }
       
       func recordDraw(_ taskID: UUID) {
           // 记录抽取历史
       }
   }
   ```
2. 修改 `ContextQuestEngine.generateDailyQuests`:
   - 替换 mock 数据 `fetchCurrentContext()` 为真实 `ContextMonitor.shared.currentContext`
   - 使用 `WeatherFilterEngine` 计算权重
3. 集成测试：确保整个流程无 error

---

### 5.3 任务依赖图 (Mermaid)

```mermaid
graph TD
    T01["T01: 项目基础设施 + 类型定义扩展"] --> T02["T02: 场景类型标注 + 数据层"]
    T01 --> T03["T03: 天气权重引擎扩展"]
    T02 --> T04["T04: 塔罗牌引擎重构 + 视图集成"]
    T03 --> T04
    T04 --> T05["T05: 概率均匀分布 + 集成测试"]
    
    style T01 fill:#ff9999
    style T02 fill:#99ccff
    style T03 fill:#99ccff
    style T04 fill:#99ff99
    style T05 fill:#ffcc99
```

---

## 6. 共享知识 (跨文件约定)

### 6.1 场景类型标注规范

**标注原则** (写入 `QuestTemplate+SceneType.swift` 文档注释):

```swift
/// sceneType 标注规范：
/// 1. .outdoor: 任务描述明确要求或强烈建议户外环境
///    - 示例："慢跑"、"野餐"、"寻找日落"
/// 2. .indoor: 任务描述明确要求或强烈建议室内环境
///    - 示例："阅读"、"手工艺"、"整理房间"
/// 3. .neutral: 室内外皆可，或主要取决于用户选择
///    - 示例："联系旧友"（可电话可见面）、"感恩练习"
```

### 6.2 天气权重调整规则

**约定** (写入 `WeatherFilterEngine.swift` 文档注释):

```swift
/// 权重调整规则约定：
/// 1. 乘数范围：0.1 ~ 2.0 (过低会导致任务几乎不被推荐，过高会过度推荐)
/// 2. 天气条件优先级：storm > heavyRain > rainy > cloudy > sunny
/// 3. 复合条件（如 heavyRain + night）会累积乘数中
/// 4. 最终权重低于 0.1 时，强制设为 0.1 (避免任务完全消失)
```

### 6.3 温度感知约定

**约定** (写入 `WeatherCondition+Extensions.swift`):

```swift
/// 温度分级 (摄氏度):
/// - extremeCold: < 0°C
/// - cold: 0°C ~ 10°C
/// - comfortable: 10°C ~ 26°C
/// - warm: 26°C ~ 35°C
/// - extremeHot: > 35°C
```

### 6.4 数据模型统一约定

**QuestTemplate vs TarotTask**:
- `QuestTemplate` 是**数据源**，用于权重计算、任务生成
- `TarotTask` 是**展示类型**，用于塔罗牌特殊动画、符号展示
- 两者之间通过 `category`、`title` 等字段建立映射关系

### 6.5 API 响应格式

本文档不涉及网络请求，因此无需定义 API 响应格式。

---

## 7. 待明确事项 (Anything UNCLEAR)

### 7.1 需要 PM 确认的问题

| 问题 | 当前假设 | 需要确认 |
|------|---------|---------|
| **Q1**: 53个模板的 `sceneType` 标注是否需要 PM 审核？ | 假设架构师可基于规则自动标注 | 建议 PM 快速审核标注结果 |
| **Q2**: `TarotTask` 的 `tarotSymbol` 和 `arcanaType` 是否还需要？ | 假设需要保留用于塔罗牌展示动画 | 确认是否可以在 `QuestTemplate` 中新增可选字段 |
| **Q3**: 概率均匀分布 (P1) 的"最近抽取惩罚"时间窗口是多久？ | 假设 1 小时 | 确认时间窗口和惩罚力度 |
| **Q4**: 温度感知 (P1) 的具体阈值如何设定？ | 假设 <0°C 和 >35°C 为极端温度 | 确认阈值和权重调整幅度 |

### 7.2 技术风险

| 风险 | 影响 | 缓解措施 |
|------|------|---------|
| **R1**: WeatherKit 在模拟器上无法返回真实数据 | 开发阶段无法测试真实天气权重 | 使用 `ContextMonitor.applyFallbackContext()` 的 mock 数据，或注入自定义 `EnvironmentContext` |
| **R2**: 53个模板的 `sceneType` 标注可能有争议 | 影响天气权重准确性 | 建立标注文档，允许后续迭代优化 |
| **R3**: `TarotDeckEngine` 重构可能影响现有动画 | 需要同步修改 `TarotAnimationCoordinator` | 在 T04 任务中预留足够测试时间 |

### 7.3 假设

1. **假设1**: 用户已授权定位权限和天气权限 (否则使用 fallback context)
2. **假设2**: iOS 17+ 系统，支持 Swift 6 @Observable 宏
3. **假设3**: `QuestTemplateRepository.allTemplates` 是唯一的任务数据源，无需从服务器动态获取

---

## 8. 附录：53个模板的 sceneType 标注示例

以下是部分模板的标注示例（完整标注在 T02 任务中完成）：

```swift
// Outdoor (13个)
QuestTemplate(
    title: "晨间慢跑",
    description: "在清晨的微风中慢跑3公里。",
    category: .outdoor,
    sceneType: .outdoor, // 明确户外
    baseXP: 50,
    tags: ["morning", "sport"]
),
QuestTemplate(
    title: "寻找日落",
    description: "找到一个视野开阔的地方观看日落。",
    category: .outdoor,
    sceneType: .outdoor, // 需要户外视野
    baseXP: 30,
    tags: ["evening"]
),

// Culture (10个)
QuestTemplate(
    title: "参观博物馆",
    description: "去当地博物馆看一个特展。",
    category: .culture,
    sceneType: .indoor, // 博物馆室内
    baseXP: 80,
    tags: ["indoor", "learn"]
),
QuestTemplate(
    title: "探索书店",
    description: "走进一家书店，翻阅三本你平时不看的书。",
    category: .culture,
    sceneType: .indoor, // 书店室内
    baseXP: 40,
    tags: ["explore"]
),

// Social (10个)
QuestTemplate(
    title: "赞美陌生人",
    description: "真诚地赞美一位陌生人的穿搭或行为。",
    category: .social,
    sceneType: .neutral, // 可在户外或室内
    baseXP: 60,
    difficulty: 3,
    tags: ["brave"]
),

// Introspective (10个)
QuestTemplate(
    title: "五分钟冥想",
    description: "专注于呼吸，进行五分钟冥想。",
    category: .introspective,
    sceneType: .neutral, // 可室内可户外
    baseXP: 30,
    tags: ["mind"]
),

// Nightlife (10个)
QuestTemplate(
    title: "微醺时刻",
    description: "去酒吧或在家调制一杯鸡尾酒。",
    category: .nightlife,
    sceneType: .neutral, // 可户外(酒吧)可室内(在家)
    baseXP: 45,
    tags: ["night", "drink"]
)
```

---

## 9. 总结

本架构设计选择了**方案A**（扩展 QuestTemplate），通过：
1. **统一数据类型**：让 QuestTemplate 遵循 TaskWeightable 协议
2. **标注 sceneType**：为53个模板添加场景类型标注
3. **扩展天气感知**：从4种天气增加到8+种，支持温度感知
4. **优化概率分布**：引入最近抽取惩罚机制 (P1)

**实施顺序**：T01 → T02 → T03 → T04 → T05

**预期交付物**：
- 修改4个现有文件 (QuestModels.swift, TarotTask.swift, WeatherFilterEngine.swift, TarotDeckEngine.swift)
- 新增3个文件 (QuestTemplate+SceneType.swift, ProbabilityEqualizer.swift, WeatherCondition+Extensions.swift)
- 更新视图层以适配新的数据类型

---

**文档结束** | **架构师**: 高见远 | **日期**: 2025-01-18
