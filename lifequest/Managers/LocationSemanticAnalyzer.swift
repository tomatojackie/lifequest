// MARK: - LocationSemanticAnalyzer.swift
import Foundation
import CoreLocation

/// 位置语义类型
enum LocationSemanticType: String, Codable {
    case downtown
    case residential
    case suburban
    case park
    case mall
    case unknown
}

/// 位置语义分析器
/// 负责根据 CLPlacemark 原始数据分析出 LIFE QUEST 定义的语义化位置类型
struct LocationSemanticAnalyzer {
    
    // MARK: - Rule System
    
    /// 分析规则协议
    protocol AnalysisRule {
        func evaluate(_ placemark: CLPlacemark) -> LocationSemanticType?
    }
    
    /// 关键词匹配规则
    struct KeywordRule: AnalysisRule {
        let keywords: [String]
        let targetType: LocationSemanticType
        let fields: [KeyPath<CLPlacemark, String?>]
        
        func evaluate(_ placemark: CLPlacemark) -> LocationSemanticType? {
            for field in fields {
                guard let value = placemark[keyPath: field]?.lowercased() else { continue }
                for keyword in keywords {
                    if value.contains(keyword.lowercased()) {
                        return targetType
                    }
                }
            }
            return nil
        }
    }
    
    /// 兴趣点区域规则
    struct AreaOfInterestRule: AnalysisRule {
        let keywords: [String]
        let targetType: LocationSemanticType
        
        func evaluate(_ placemark: CLPlacemark) -> LocationSemanticType? {
            guard let areas = placemark.areasOfInterest else { return nil }
            for area in areas {
                let lowerArea = area.lowercased()
                for keyword in keywords {
                    if lowerArea.contains(keyword.lowercased()) {
                        return targetType
                    }
                }
            }
            return nil
        }
    }
    
    // MARK: - Configuration
    
    private let rules: [AnalysisRule]
    
    init() {
        self.rules = [
            // 1. 公园/花园 (优先判定)
            AreaOfInterestRule(
                keywords: ["Park", "Garden", "Forest", "Reserve", "公园", "植物园", "森林"],
                targetType: .park
            ),
            KeywordRule(
                keywords: ["Park", "Garden", "公园"],
                targetType: .park,
                fields: [\.name, \.thoroughfare]
            ),
            
            // 2. 商场/商业中心
            KeywordRule(
                keywords: ["Mall", "Plaza", "Center", "Square", "Market", "Shopping", "商场", "广场", "购物中心"],
                targetType: .mall,
                fields: [\.name, \.thoroughfare, \.subThoroughfare]
            ),
            
            // 3. 市中心/CBD (基于行政区划)
            KeywordRule(
                keywords: ["Downtown", "CBD", "Central", "市中心", "中心区"],
                targetType: .downtown,
                fields: [\.subLocality, \.locality]
            ),
            
            // 4. 住宅区
            KeywordRule(
                keywords: ["Residential", "Apartment", "Estate", "Village", "Condo", "小区", "公寓", "住宅"],
                targetType: .residential,
                fields: [\.subLocality, \.name]
            ),
            
            // 5. 郊区 (基于关键词，实际可能需要更复杂的密度分析，这里简化)
            KeywordRule(
                keywords: ["Suburb", "Outskirt", "郊区"],
                targetType: .suburban,
                fields: [\.subLocality, \.locality]
            )
        ]
    }
    
    // MARK: - Public API
    
    /// 分析位置语义
    /// - Parameter placemark: CoreLocation 地标对象
    /// - Returns: 推断出的语义类型，如果无法推断则返回 unknown
    func analyze(_ placemark: CLPlacemark) -> LocationSemanticType {
        for rule in rules {
            if let type = rule.evaluate(placemark) {
                return type
            }
        }
        
        // 默认规则：如果没有任何匹配，但有行政区信息，默认为 unknown
        // 这里可以扩展更多启发式规则
        return .unknown
    }
}
