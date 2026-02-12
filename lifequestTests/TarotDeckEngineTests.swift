// MARK: - TarotDeckEngineTests.swift
import XCTest
@testable import lifequest

final class TarotDeckEngineTests: XCTestCase {
    
    var engine: TarotDeckEngine!
    
    override func setUp() {
        super.setUp()
        // 使用固定种子以确保测试确定性
        engine = TarotDeckEngine(seed: 12345)
    }
    
    override func tearDown() {
        engine = nil
        super.tearDown()
    }
    
    // MARK: - Mock Data
    
    private var mockTasks: [TarotTask] {
        return [
            TarotTask(title: "Outdoor Task", description: "Run", xp: 10, difficulty: 1, sceneType: .outdoor, tarotSymbol: "Sun", arcanaType: .major, baseWeight: 1.0),
            TarotTask(title: "Indoor Task", description: "Read", xp: 10, difficulty: 1, sceneType: .indoor, tarotSymbol: "Hermit", arcanaType: .major, baseWeight: 1.0),
            TarotTask(title: "Social Task", description: "Party", xp: 10, difficulty: 1, sceneType: .neutral, tarotSymbol: "Cups", arcanaType: .minor, baseWeight: 1.0)
        ]
    }
    
    // MARK: - Tests
    
    func testNoDuplicateDraw() {
        // Given
        let tasks = mockTasks
        let context = EnvironmentContext.mock(weather: .sunny, time: Date(), locationType: .park)
        engine.loadDeck(tasks, context: context)
        
        // When
        let drawn = engine.draw(count: 3, context: context)
        
        // Then
        XCTAssertEqual(drawn.count, 3)
        let uniqueIDs = Set(drawn.map { $0.id })
        XCTAssertEqual(uniqueIDs.count, 3, "Should not draw duplicate cards")
    }
    
    func testHeavyRainLowersOutdoorWeight() {
        // Given
        // 我们通过多次抽取来验证概率倾向，或者检查 engine 内部逻辑
        // 由于 engine 内部逻辑是私有的，我们通过大量抽取统计来验证 (Monte Carlo method)
        // 或者我们可以信任 WeatherFilterEngine 的单元测试，这里只测试集成
        
        // 这里采用更直接的方式：创建一个只有两个任务的牌组，调整环境，看是否几乎总是抽到高权重那个
        // Outdoor vs Indoor. Heavy Rain -> Outdoor * 0.3 (0.3), Indoor * 1.0 (1.0). Ratio 1:3.3
        
        let outdoorTask = TarotTask(title: "Outdoor", description: "", xp: 10, difficulty: 1, sceneType: .outdoor, tarotSymbol: "A", arcanaType: .major, baseWeight: 100.0)
        let indoorTask = TarotTask(title: "Indoor", description: "", xp: 10, difficulty: 1, sceneType: .indoor, tarotSymbol: "B", arcanaType: .major, baseWeight: 1.0)
        
        let tasks = [outdoorTask, indoorTask]
        let rainContext = EnvironmentContext.mock(weather: .heavyRain, time: Date(), locationType: .home)
        
        // With heavy rain, outdoor weight becomes 30, indoor stays 1. Outdoor is still favored but less so?
        // Wait, 100 * 0.3 = 30. Indoor 1. Ratio 30:1. Still Outdoor wins.
        // Let's make base weights equal.
        // Outdoor 1.0 * 0.3 = 0.3. Indoor 1.0. Ratio 0.3 : 1. Indoor is ~3x more likely.
        
        let tasksEqual = [
            TarotTask(title: "Outdoor", description: "", xp: 10, difficulty: 1, sceneType: .outdoor, tarotSymbol: "A", arcanaType: .major, baseWeight: 1.0),
            TarotTask(title: "Indoor", description: "", xp: 10, difficulty: 1, sceneType: .indoor, tarotSymbol: "B", arcanaType: .major, baseWeight: 1.0)
        ]
        
        engine.loadDeck(tasksEqual, context: rainContext)
        
        var outdoorCount = 0
        var indoorCount = 0
        let trials = 1000
        
        for _ in 0..<trials {
            engine.resetDeck() // 每次重置
            // 注意：resetDeck 会重新 shuffle，且 draw 会重新计算权重
            // 我们需要重新 loadDeck 吗？不需要，draw(count:context:) 会用传入的 context 计算
            
            // 为了避免 drawnCards 影响 (不重复抽取)，每次只抽 1 张
            let result = engine.draw(count: 1, context: rainContext)
            if let task = result.first {
                if task.sceneType == .outdoor { outdoorCount += 1 }
                if task.sceneType == .indoor { indoorCount += 1 }
            }
            engine.resetDeck()
        }
        
        // Expect indoor to be significantly higher
        // Ratio roughly 1:3.3 (0.3 vs 1.0). Indoor probability ~77%.
        print("Rain Test - Outdoor: \(outdoorCount), Indoor: \(indoorCount)")
        XCTAssertTrue(indoorCount > outdoorCount, "Heavy rain should favor indoor tasks")
    }
    
    func testShuffleEffectiveness() {
        // Given
        let tasks = (0..<10).map { i in
            TarotTask(title: "Task \(i)", description: "", xp: 10, difficulty: 1, sceneType: .neutral, tarotSymbol: "\(i)", arcanaType: .minor, baseWeight: 1.0)
        }
        let context = EnvironmentContext.mock(weather: .sunny, time: Date(), locationType: .park)
        
        engine.loadDeck(tasks, context: context)
        let order1 = engine.deck.map { $0.id }
        
        // When
        engine.shuffle()
        let order2 = engine.deck.map { $0.id }
        
        // Then
        XCTAssertNotEqual(order1, order2, "Shuffle should change deck order (probability of same order is extremely low)")
    }
}

// MARK: - EnvironmentContext Mock Helper

extension EnvironmentContext {
    static func mock(weather: WeatherCondition, time: Date, locationType: LocationSemanticType) -> EnvironmentContext {
        // 假设 EnvironmentContext 有一个内部构造器或者我们可以通过某种方式构建
        // 由于 EnvironmentContext 定义在其他文件中，且可能只有 internal init
        // 这里我们需要确保 EnvironmentContext 是可构建的。
        // 如果 EnvironmentContext 没有公开构造器，我们需要在 ContextMonitor.swift 中添加或在此添加扩展
        // 假设之前已生成 EnvironmentContext，这里直接使用其成员初始化 (如果可用)
        // 暂时假设有如下构造器 (根据之前 ContextMonitor 的生成逻辑)
        return EnvironmentContext(
            weatherCondition: weather,
            temperature: Measurement(value: 20, unit: .celsius),
            isDaylight: true,
            semanticLocationType: locationType,
            lastUpdated: time
        )
    }
}
