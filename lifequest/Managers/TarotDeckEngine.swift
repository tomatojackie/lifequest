// MARK: - TarotDeckEngine.swift
import Foundation
import Combine // 添加 Combine 导入以支持 ObservableObject
import GameplayKit // 用于确定性随机数 (GKMersenneTwisterRandomSource)

/// 塔罗牌库引擎
/// 负责洗牌、权重计算和抽取逻辑
/// 修改：支持 QuestTemplate (统一任务池)
@Observable // 使用 Swift 6 @Observable 宏
final class TarotDeckEngine {
    // MARK: - Properties
    
    private(set) var deck: [QuestTemplate] = []
    private(set) var drawnCards: [QuestTemplate] = []
    
    // MARK: - Private Properties
    
    private let randomSource: GKRandomSource
    private let weatherFilterEngine = WeatherFilterEngine()
    
    // MARK: - Initialization
    
    init(seed: UInt64? = nil) {
        if let seed = seed {
            self.randomSource = GKMersenneTwisterRandomSource(seed: seed)
        } else {
            self.randomSource = GKMersenneTwisterRandomSource()
        }
    }
    
    // MARK: - Public Methods
    
    /// 加载并洗牌 (修改：接受 QuestTemplate 数组)
    func loadDeck(_ templates: [QuestTemplate], context: EnvironmentContext) {
        // 1. 计算权重
        let _ = calculateWeights(for: templates, context: context) // 仅计算，暂不使用返回值
        
        // 2. 根据权重构建牌库 (权重越高，出现概率越大，或者在抽取时处理)
        // 这里我们保存带权重的任务列表，在 draw 时处理
        self.deck = templates // 暂时保存原始列表
        self.drawnCards = []
        
        // 3. 初始洗牌
        shuffle()
    }
    
    /// 洗牌
    func shuffle() {
        // 使用 GameplayKit 的 shuffle
        let shuffled = randomSource.arrayByShufflingObjects(in: deck) as? [QuestTemplate]
        self.deck = shuffled ?? deck
    }
    
    /// 重置牌库
    func resetDeck() {
        self.drawnCards = []
        // 重新洗牌
        shuffle()
    }
    
    /// 抽取卡牌
    /// - Parameter count: 抽取数量
    /// - Parameter context: 环境上下文 (用于实时权重调整)
    /// - Returns: 抽中的卡牌数组
    func draw(count: Int, context: EnvironmentContext) -> [QuestTemplate] {
        guard !deck.isEmpty else { return [] }
        
        var results: [QuestTemplate] = []
        var currentDeck = deck.filter { task in
            !drawnCards.contains(where: { $0.id == task.id })
        }
        
        // 计算当前卡池的权重
        var weightedDeck = calculateWeights(for: currentDeck, context: context)
        
        for _ in 0..<count {
            guard let selected = weightedRandomSelection(from: weightedDeck) else { break }
            
            results.append(selected)
            drawnCards.append(selected)
            
            // 移除已抽取的卡牌，避免重复
            weightedDeck.removeAll { $0.task.id == selected.id }
            currentDeck.removeAll { $0.id == selected.id }
            
            // 如果没牌了，停止
            if weightedDeck.isEmpty { break }
        }
        
        return results
    }
    
    // MARK: - Private Methods
    
    /// 计算权重 (使用 WeatherFilterEngine)
    private func calculateWeights(for tasks: [QuestTemplate], context: EnvironmentContext) -> [(task: QuestTemplate, weight: Double)] {
        // 使用 WeatherFilterEngine 计算基础权重调整
        var weightedTasks = weatherFilterEngine.calculateWeights(for: tasks, context: context)
        
        // 应用额外的 TarotDeckEngine 特定规则 (如果有)
        weightedTasks = weightedTasks.map { item in
            var weight = item.weight
            
            // 4. 难度平衡 (可选)
            // 稍微降低极高难度任务的基础权重，防止连续出现
            if item.task.difficulty >= 5 {
                weight *= 0.8
            }
            
            // 约束：最低权重 >= 0.1
            weight = max(0.1, weight)
            
            return (item.task, weight)
        }
        
        return weightedTasks
    }
    
    /// 加权随机选择
    private func weightedRandomSelection(from weightedTasks: [(task: QuestTemplate, weight: Double)]) -> QuestTemplate? {
        guard !weightedTasks.isEmpty else { return nil }
        
        let totalWeight = weightedTasks.reduce(0) { $0 + $1.weight }
        guard totalWeight > 0 else { return weightedTasks.first?.task }
        
        // 使用 deterministic random source
        let randomValue = Double(randomSource.nextUniform()) * totalWeight
        
        var currentWeight = 0.0
        for item in weightedTasks {
            currentWeight += item.weight
            if randomValue < currentWeight {
                return item.task
            }
        }
        
        return weightedTasks.last?.task
    }
}
