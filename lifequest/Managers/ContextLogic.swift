// MARK: - ContextLogic.swift
import Foundation
import CoreLocation
import WeatherKit

// MARK: - 1. ContextSnapshot
struct ContextSnapshot: Sendable {
    let date: Date
    let coordinate: CLLocationCoordinate2D?
    let temperature: Measurement<UnitTemperature>?
    let weatherCondition: LQWeatherCondition?
    let isRaining: Bool
    let isNight: Bool
    let locationType: LocationType
    
    enum LocationType: String {
        case park
        case commercial
        case residential
        case unknown
    }
    
    // 简化版初始化，实际项目中会从各 Manager 获取
    init(
        date: Date = Date(),
        coordinate: CLLocationCoordinate2D? = nil,
        temperature: Measurement<UnitTemperature>? = nil,
        weatherCondition: LQWeatherCondition? = nil,
        isRaining: Bool = false,
        isNight: Bool = false,
        locationType: LocationType = .unknown
    ) {
        self.date = date
        self.coordinate = coordinate
        self.temperature = temperature
        self.weatherCondition = weatherCondition
        self.isRaining = isRaining
        self.isNight = isNight
        self.locationType = locationType
    }
}

// MARK: - 2. QuestWeightCalculator
struct QuestWeightCalculator {
    
    /// 纯函数计算权重
    /// - Parameters:
    ///   - template: 任务模板
    ///   - context: 环境快照
    /// - Returns: 调整后的权重
    static func calculate(template: QuestTemplate, context: ContextSnapshot) -> Double {
        var weight = template.baseWeight
        
        // 规则 1: 下雨
        if context.isRaining {
            if template.category == .outdoor {
                weight *= 0.3
            } else if template.category == .culture {
                weight *= 1.5
            } else if template.category == .introspective {
                weight *= 1.2 // 下雨天也适合内省
            }
        }
        
        // 规则 2: 夜晚
        if context.isNight {
            if template.category == .nightlife {
                weight *= 2.0
            } else if template.category == .outdoor {
                // 夜跑除外，一般户外减少
                if template.tags.contains("night") {
                    weight *= 1.5
                } else {
                    weight *= 0.5
                }
            } else if template.category == .social {
                 weight *= 1.2 // 晚上适合聚会
            }
        } else {
            // 白天
            if template.category == .nightlife {
                weight *= 0.1
            }
        }
        
        // 规则 3: 地点 (Mock)
        switch context.locationType {
        case .park:
            if template.category == .outdoor { weight *= 1.5 }
        case .commercial:
            if template.category == .culture || template.category == .social { weight *= 1.3 }
        default:
            break
        }
        
        // 规则 4: 时间 (Morning)
        let hour = Calendar.current.component(.hour, from: context.date)
        if hour >= 5 && hour <= 9 {
            if template.tags.contains("morning") {
                weight *= 2.0
            }
        }
        
        return max(0.01, weight) // 保证最小权重不为0
    }
}

// MARK: - 3. WeightedRandomSelector
struct WeightedRandomSelector {
    
    /// O(n) 加权随机选择
    /// - Parameter items: (Item, Weight) 数组
    /// - Returns: 随机选中的 Item
    static func select<T>(from items: [(T, Double)]) -> T? {
        guard !items.isEmpty else { return nil }
        
        let totalWeight = items.reduce(0) { $0 + $1.1 }
        guard totalWeight > 0 else { return items.randomElement()?.0 }
        
        let randomValue = Double.random(in: 0..<totalWeight)
        var currentSum = 0.0
        
        for (item, weight) in items {
            currentSum += weight
            if randomValue < currentSum {
                return item
            }
        }
        
        return items.last?.0
    }
    
    /// 选择多个不重复的 item
    static func selectMultiple<T: Hashable>(from items: [(T, Double)], count: Int) -> [T] {
        var result: [T] = []
        var remainingItems = items
        
        for _ in 0..<count {
            guard let selected = select(from: remainingItems) else { break }
            result.append(selected)
            
            // 移除已选，避免重复
            remainingItems.removeAll { $0.0 == selected }
            
            if remainingItems.isEmpty { break }
        }
        
        return result
    }
}
