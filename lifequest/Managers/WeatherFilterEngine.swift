// MARK: - WeatherFilterEngine.swift
import Foundation

// MARK: - Protocols

/// 任务权重计算协议
protocol TaskWeightable {
    var sceneType: TaskSceneType { get }
    var isSocial: Bool { get }
}

// MARK: - Models

/// 任务场景类型
enum TaskSceneType: String, Codable {
    case indoor
    case outdoor
    case neutral // 室内外皆可，不受天气影响
}

/// 任务模型 (简化版，用于转盘输入)
struct TaskItem: Identifiable, Equatable, TaskWeightable {
    let id = UUID()
    var name: String
    var xp: Int
    var difficulty: Int
    var sceneType: TaskSceneType
    var isSocial: Bool = false // 补充：用于 mall/downtown 判定
}

// MARK: - Engine

/// 天气过滤引擎
/// 负责根据环境上下文调整任务权重
struct WeatherFilterEngine {
    
    /// 权重调整规则
    private struct WeightRule {
        let condition: (EnvironmentContext) -> Bool
        let multiplier: Double
        let targetScene: TaskSceneType? // nil 表示所有
        let isSocialOnly: Bool
    }
    
    private let rules: [WeightRule]
    
    init() {
        self.rules = [
            // 天气规则 - 户外
            WeightRule(condition: { $0.weatherCondition == .heavyRain }, multiplier: 0.3, targetScene: .outdoor, isSocialOnly: false),
            WeightRule(condition: { $0.weatherCondition == .rainy }, multiplier: 0.6, targetScene: .outdoor, isSocialOnly: false),
            WeightRule(condition: { $0.weatherCondition == .sunny }, multiplier: 1.3, targetScene: .outdoor, isSocialOnly: false),
            WeightRule(condition: { $0.weatherCondition == .storm }, multiplier: 0.1, targetScene: .outdoor, isSocialOnly: false),
            
            // 时间规则 - 户外 (夜间)
            WeightRule(condition: { !$0.isDaylight }, multiplier: 0.7, targetScene: .outdoor, isSocialOnly: false),
            
            // 地点规则 - 社交
            WeightRule(
                condition: { $0.semanticLocationType == .mall || $0.semanticLocationType == .downtown },
                multiplier: 1.2,
                targetScene: nil,
                isSocialOnly: true
            )
        ]
    }
    
    // MARK: - Public API
    
    /// 计算任务权重 (泛型版本)
    /// - Parameters:
    ///   - tasks: 符合 TaskWeightable 的任务列表
    ///   - context: 环境上下文
    /// - Returns: 带权重的任务列表 (任务, 权重)
    func calculateWeights<T: TaskWeightable>(for tasks: [T], context: EnvironmentContext) -> [(task: T, weight: Double)] {
        return tasks.map { task in
            var weight = 1.0
            
            for rule in rules {
                // 检查条件是否满足
                guard rule.condition(context) else { continue }
                
                // 检查场景是否匹配
                if let targetScene = rule.targetScene, targetScene != task.sceneType {
                    continue
                }
                
                // 检查社交属性是否匹配
                if rule.isSocialOnly && !task.isSocial {
                    continue
                }
                
                // 应用乘数
                weight *= rule.multiplier
            }
            
            // 约束：最低权重 >= 0.1
            weight = max(0.1, weight)
            
            return (task, weight)
        }
    }

    /// 计算任务权重 (Legacy support for TaskItem)
    /// - Parameters:
    ///   - tasks: 原始任务列表
    ///   - context: 环境上下文
    /// - Returns: 带权重的任务列表 (任务, 权重)
    func calculateWeights(for tasks: [TaskItem], context: EnvironmentContext) -> [(task: TaskItem, weight: Double)] {
        // 明确调用泛型版本，避免递归
        let genericResult: [(task: TaskItem, weight: Double)] = calculateWeights(for: tasks as [TaskItem], context: context)
        return genericResult
    }
    
    /// 加权随机选择
    /// - Parameters:
    ///   - weightedTasks: 带权重的任务列表
    /// - Returns: 选中的任务，如果列表为空则返回 nil
    func weightedRandomSelection(from weightedTasks: [(task: TaskItem, weight: Double)]) -> TaskItem? {
        guard !weightedTasks.isEmpty else { return nil }
        
        let totalWeight = weightedTasks.reduce(0) { $0 + $1.weight }
        guard totalWeight > 0 else { return weightedTasks.first?.task }
        
        let randomValue = Double.random(in: 0..<totalWeight)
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

// MARK: - Unit Testing Support

#if DEBUG
extension WeatherFilterEngine {
    static func runTests() {
        print("--- WeatherFilterEngine Tests Start ---")
        
        let engine = WeatherFilterEngine()
        let outdoorTask = TaskItem(name: "Run", xp: 10, difficulty: 1, sceneType: .outdoor)
        let _ = TaskItem(name: "Read", xp: 5, difficulty: 1, sceneType: .indoor) // Indoor task unused in current tests
        let socialTask = TaskItem(name: "Party", xp: 20, difficulty: 2, sceneType: .indoor, isSocial: true)
        
        // Case 1: Sunny Day
        let sunnyContext = EnvironmentContext(
            city: "Test",
            semanticLocationType: .park,
            weatherCondition: .sunny,
            temperature: 25,
            isDaylight: true,
            environmentTags: []
        )
        
        let w1 = engine.calculateWeights(for: [outdoorTask], context: sunnyContext)
        assert(abs(w1[0].weight - 1.3) < 0.01, "Sunny should boost outdoor task (Expected 1.3, got \(w1[0].weight))")
        print("✅ Case 1 Passed")
        
        // Case 2: Heavy Rain + Night
        let stormNightContext = EnvironmentContext(
            city: "Test",
            semanticLocationType: .residential,
            weatherCondition: .heavyRain,
            temperature: 10,
            isDaylight: false,
            environmentTags: []
        )
        
        let w2 = engine.calculateWeights(for: [outdoorTask], context: stormNightContext)
        // 0.3 (heavyRain) * 0.7 (night) = 0.21
        assert(abs(w2[0].weight - 0.21) < 0.01, "Heavy Rain + Night should reduce outdoor task (Expected 0.21, got \(w2[0].weight))")
        print("✅ Case 2 Passed")
        
        // Case 3: Mall Social
        let mallContext = EnvironmentContext(
            city: "Test",
            semanticLocationType: .mall,
            weatherCondition: .cloudy,
            temperature: 20,
            isDaylight: true,
            environmentTags: []
        )
        
        let w3 = engine.calculateWeights(for: [socialTask], context: mallContext)
        assert(abs(w3[0].weight - 1.2) < 0.01, "Mall should boost social task (Expected 1.2, got \(w3[0].weight))")
        print("✅ Case 3 Passed")
        
        print("--- WeatherFilterEngine Tests Finished ---")
    }
}
#endif
