// MARK: - WeatherManager.swift
import Foundation
import WeatherKit
import CoreLocation
import SwiftUI

/// 天气状况枚举
/// 描述 LIFE QUEST 环境感知系统中的简化天气状态
enum WeatherCondition: String, Codable {
    case sunny
    case cloudy
    case rainy
    case heavyRain
    case storm
    case unknown
}

/// 天气快照
/// 用于 UI 展示和环境上下文判断的简化数据结构
struct WeatherSnapshot: Equatable {
    /// 温度 (摄氏度)
    let temperature: Double
    /// 天气状况
    let condition: WeatherCondition
    /// 是否为白天
    let isDaylight: Bool
    /// 云量 (0.0 - 1.0)
    let cloudCover: Double
    /// 降水强度 (mm/h)
    let precipitationIntensity: Double
    /// 是否正在降水
    let isPrecipitating: Bool
    /// 原始描述
    let description: String
}

/// 天气管理器
/// 负责与 WeatherKit 交互，获取并处理天气数据
@MainActor
@Observable
final class WeatherManager {
    // MARK: - Published Properties
    
    var weather: WeatherSnapshot?
    var errorMessage: String?
    var isLoading: Bool = false
    
    // MARK: - Private Properties
    
    private let service = WeatherService.shared
    
    // MARK: - Public Methods
    
    /// 获取指定位置的天气信息
    /// - Parameter location: 目标地理位置
    func fetchWeather(for location: CLLocation) async {
        isLoading = true
        errorMessage = nil
        
        do {
            // 使用 WeatherKit 获取当前天气
            let weather = try await service.weather(for: location)
            let current = weather.currentWeather
            
            // 处理数据并生成快照
            self.weather = processWeatherData(current)
            print("WeatherManager: 天气更新成功 - \(self.weather?.condition.rawValue ?? "unknown")")
            
        } catch {
            print("WeatherManager: 获取天气失败 - \(error.localizedDescription)")
            errorMessage = "无法获取天气信息: \(error.localizedDescription)"
            // 在这里可以处理特定的 WeatherKit 错误，例如未授权等
        }
        
        isLoading = false
    }
    
    // MARK: - Private Methods
    
    /// 将 WeatherKit 的原始数据转化为 LIFE QUEST 的简化结构
    private func processWeatherData(_ current: CurrentWeather) -> WeatherSnapshot {
        // 提取基础数据
        let tempCelsius = current.temperature.converted(to: .celsius).value
        let cloudCover = current.cloudCover
        let isDaylight = current.isDaylight
        
        // 转换降水强度 (mm/h)
        // UnitSpeed 没有 millimetersPerHour，需手动转换
        // 1 m/s = 3600 m/h = 3,600,000 mm/h
        let precipitationIntensity = current.precipitationIntensity.converted(to: .metersPerSecond).value * 1000 * 3600
        
        // 确定天气状况
        let condition = determineWeatherCondition(
            originalCondition: current.condition,
            precipitationIntensity: precipitationIntensity,
            cloudCover: cloudCover
        )
        
        // 判断是否正在降水
        // WeatherKit 的 condition 包含降水信息，也可以通过 precipitationIntensity > 0 判断
        // 这里结合 condition 和 intensity
        let isPrecipitating = precipitationIntensity > 0 || isPrecipitationCondition(current.condition)
        
        return WeatherSnapshot(
            temperature: tempCelsius,
            condition: condition,
            isDaylight: isDaylight,
            cloudCover: cloudCover,
            precipitationIntensity: precipitationIntensity,
            isPrecipitating: isPrecipitating,
            description: current.condition.description
        )
    }
    
    /// 判断是否为降水类天气
    private func isPrecipitationCondition(_ condition: WeatherKit.WeatherCondition) -> Bool {
        switch condition {
        case .drizzle, .rain, .heavyRain, .freezingDrizzle, .freezingRain, .hail, .sleet, .snow, .sunShowers, .thunderstorms, .isolatedThunderstorms, .scatteredThunderstorms, .strongStorms, .blowingSnow, .wintryMix:
            return true
        default:
            return false
        }
    }
    
    /// 根据规则判定 LIFE QUEST 的天气状态
    private func determineWeatherCondition(
        originalCondition: WeatherKit.WeatherCondition,
        precipitationIntensity: Double,
        cloudCover: Double
    ) -> WeatherCondition {
        
        // 1. 优先判断风暴
        // 如果原始状态包含雷暴，或者是强风暴
        switch originalCondition {
        case .thunderstorms, .strongStorms, .isolatedThunderstorms, .scatteredThunderstorms, .hurricane, .tropicalStorm:
            return .storm
        default:
            break
        }
        
        // 2. 判断暴雨 / 强降水
        // 阈值设定：例如 > 7.6 mm/h 为大雨 (参考气象标准，这里简化设定)
        // 或者原始状态明确为 heavyRain
        if originalCondition == .heavyRain || precipitationIntensity > 7.6 {
            return .heavyRain
        }
        
        // 3. 判断普通降雨
        if isPrecipitationCondition(originalCondition) || precipitationIntensity > 0 {
            return .rainy
        }
        
        // 4. 判断多云
        // 云量 > 0.6 视为 cloudy
        if cloudCover > 0.6 || originalCondition == .cloudy || originalCondition == .mostlyCloudy {
            return .cloudy
        }
        
        // 5. 默认为晴朗 (sunny)
        // 包括 clear, mostlyClear, partlyCloudy 等
        return .sunny
    }
}
