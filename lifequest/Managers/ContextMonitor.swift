// MARK: - ContextMonitor.swift
import Foundation
import Combine
import SwiftUI
import CoreLocation

/// 环境上下文
/// 汇总了地理位置、天气、时间等所有环境感知信息
struct EnvironmentContext: Equatable {
    var city: String
    var semanticLocationType: LocationSemanticType
    var weatherCondition: LQWeatherCondition
    var temperature: Double
    var isDaylight: Bool
    var environmentTags: [String]
    
    static let empty = EnvironmentContext(
        city: "Unknown",
        semanticLocationType: .unknown,
        weatherCondition: .unknown,
        temperature: 0.0,
        isDaylight: true,
        environmentTags: []
    )
}

/// 环境感知监视器
/// 负责协调 LocationManager 和 WeatherManager，生成统一的 EnvironmentContext
@MainActor
@Observable
final class ContextMonitor {
    // MARK: - Singleton
    
    static let shared = ContextMonitor()
    
    // MARK: - Published Properties
    
    var currentContext: EnvironmentContext = .empty
    
    // MARK: - Dependencies
    
    private let locationManager = LocationManager()
    private let weatherManager = WeatherManager()
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    private var lastWeatherUpdateTime: Date?
    private let weatherThrottleInterval: TimeInterval = 30 * 60 // 30分钟
    
    // MARK: - Initialization
    
    private init() {
        setupBindings()
    }
    
    // MARK: - Public Methods
    
    func startMonitoring() {
        locationManager.requestPermission()
        locationManager.startMonitoring()
        
        // 初始检查权限状态
        checkPermissionAndFallback()
    }
    
    /// 刷新环境上下文
    /// - Parameter force: 是否强制刷新 (忽略节流)
    func refresh(force: Bool = false) async {
        // 1. 权限检查
        let status = locationManager.permissionStatus
        if status == .denied || status == .restricted {
            print("LIFE QUEST: 定位权限被拒绝，使用默认城市")
            applyFallbackContext()
            return
        }
        
        guard let location = locationManager.lastLocation else {
            print("LIFE QUEST: 无法刷新，无位置信息")
            return
        }
        
        // 2. 天气请求节流
        let now = Date()
        if !force, let lastUpdate = lastWeatherUpdateTime, now.timeIntervalSince(lastUpdate) < weatherThrottleInterval {
            print("LIFE QUEST: 天气请求过于频繁，使用缓存 (上次更新: \(lastUpdate.formatted()))")
            // 即使不请求天气，也重新生成上下文以更新时间标签
            updateContext()
            return
        }
        
        // 3. 请求天气
        print("LIFE QUEST: 开始请求天气数据...")
        await weatherManager.fetchWeather(for: location)
        lastWeatherUpdateTime = now
        updateContext()
    }
    
    // MARK: - Private Methods
    
    private func setupBindings() {
        // 监听位置变化
        locationManager.locationPublisher
            .compactMap { $0 }
            .sink { [weak self] location in
                Task { [weak self] in
                    await self?.handleLocationUpdate(location)
                }
            }
            .store(in: &cancellables)
            
        // 监听语义信息变化
        locationManager.semanticInfoPublisher
            .sink { [weak self] _ in
                self?.updateContext()
            }
            .store(in: &cancellables)
            
        // 监听权限状态变化
        locationManager.permissionPublisher
            .sink { [weak self] _ in
                self?.checkPermissionAndFallback()
            }
            .store(in: &cancellables)
    }
    
    private func handleLocationUpdate(_ location: CLLocation) async {
        print("LIFE QUEST: 检测到位置变化，尝试刷新环境...")
        await refresh(force: false)
    }
    
    private func checkPermissionAndFallback() {
        let status = locationManager.permissionStatus
        if status == .denied || status == .restricted {
            applyFallbackContext()
        }
    }
    
    private func applyFallbackContext() {
        // 默认城市上下文
        // 城市: Life City
        // 语义: Residential (安全默认值)
        // 天气: Sunny (乐观默认值)
        // 温度: 20.0
        
        let fallbackSemanticType = LocationSemanticType.residential
        let fallbackWeather = WeatherSnapshot(
            temperature: 20.0,
            condition: .sunny,
            isDaylight: true,
            cloudCover: 0.1,
            precipitationIntensity: 0.0,
            isPrecipitating: false,
            windSpeed: 0.0,
            description: "Default Sunny"
        )
        
        let tags = generateTags(semanticType: fallbackSemanticType, weather: fallbackWeather)
        
        self.currentContext = EnvironmentContext(
            city: "Life City",
            semanticLocationType: fallbackSemanticType,
            weatherCondition: fallbackWeather.condition,
            temperature: fallbackWeather.temperature,
            isDaylight: fallbackWeather.isDaylight,
            environmentTags: tags
        )
        
        print("LIFE QUEST: 已应用默认城市上下文 - \(self.currentContext)")
    }
    
    private func updateContext() {
        let location = locationManager.semanticInfo
        let weather = weatherManager.weather
        
        // 如果使用了默认上下文且没有位置信息，则跳过
        if locationManager.permissionStatus == .denied || locationManager.permissionStatus == .restricted {
            // 保持 fallback context，但可能需要更新时间标签
            // 这里简单处理：如果已是 fallback，再次调用 applyFallbackContext 刷新时间
            applyFallbackContext()
            return
        }
        
        // 推断语义位置类型
        let semanticType = location?.semanticType ?? .unknown
        
        // 生成标签
        let tags = generateTags(semanticType: semanticType, weather: weather)
        
        self.currentContext = EnvironmentContext(
            city: location?.city ?? "Unknown",
            semanticLocationType: semanticType,
            weatherCondition: weather?.condition ?? .unknown,
            temperature: weather?.temperature ?? 0.0,
            isDaylight: weather?.isDaylight ?? true,
            environmentTags: tags
        )
        
        print("LIFE QUEST: 上下文已更新 - \(self.currentContext)")
    }
    
    private func generateTags(semanticType: LocationSemanticType, weather: WeatherSnapshot?) -> [String] {
        var tags: [String] = []
        
        // 位置标签
        tags.append(semanticType.rawValue)
        
        // 天气标签
        if let w = weather {
            tags.append(w.condition.rawValue)
            if w.temperature > 30 { tags.append("hot") }
            if w.temperature < 5 { tags.append("cold") }
            if w.isPrecipitating { tags.append("wet") }
        }
        
        // 时间标签
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 6 && hour < 12 { tags.append("morning") }
        else if hour >= 12 && hour < 18 { tags.append("afternoon") }
        else if hour >= 18 && hour < 22 { tags.append("evening") }
        else { tags.append("night") }
        
        return tags
    }
}
