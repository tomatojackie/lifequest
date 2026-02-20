// MARK: - LocationManager.swift
import Foundation
import CoreLocation
import SwiftUI
import MapKit
import Combine
import Observation

/// 位置权限状态枚举
enum LocationPermissionStatus {
    case notDetermined
    case restricted
    case denied
    case authorized
    case unknown
}

/// 语义化位置信息
struct SemanticLocationInfo: Equatable {
    var city: String?
    var district: String?
    var poiName: String?
    var fullAddress: String?
    var semanticType: LocationSemanticType?
}

/// 定位管理器
/// 负责处理位置权限、获取地理位置及反向地理编码
@MainActor
@Observable
final class LocationManager: NSObject {
    // MARK: - Published Properties
    
    var lastLocation: CLLocation? {
        didSet { locationSubject.send(lastLocation) }
    }
    var permissionStatus: LocationPermissionStatus = .unknown {
        didSet { permissionSubject.send(permissionStatus) }
    }
    var semanticInfo: SemanticLocationInfo? {
        didSet { semanticInfoSubject.send(semanticInfo) }
    }
    var errorMessage: String?
    
    // MARK: - Publishers
    // 提供给外部监听 (ContextMonitor)
    
    private let locationSubject = PassthroughSubject<CLLocation?, Never>()
    var locationPublisher: AnyPublisher<CLLocation?, Never> {
        locationSubject.eraseToAnyPublisher()
    }
    
    private let permissionSubject = PassthroughSubject<LocationPermissionStatus, Never>()
    var permissionPublisher: AnyPublisher<LocationPermissionStatus, Never> {
        permissionSubject.eraseToAnyPublisher()
    }
    
    private let semanticInfoSubject = PassthroughSubject<SemanticLocationInfo?, Never>()
    var semanticInfoPublisher: AnyPublisher<SemanticLocationInfo?, Never> {
        semanticInfoSubject.eraseToAnyPublisher()
    }
    
    // MARK: - Private Properties
    
    private let locationManager = CLLocationManager()
    private var isMonitoring = false
    private let semanticAnalyzer = LocationSemanticAnalyzer()
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        setupLocationManager()
    }
    
    // MARK: - Public Methods
    
    /// 请求定位权限 (When In Use)
    /// Info.plist 需要配置 NSLocationWhenInUseUsageDescription
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    /// 开始监听显著位置变化 (省电模式)
    /// 不使用 startUpdatingLocation 以节省电量
    func startMonitoring() {
        guard !isMonitoring else { return }
        
        // 检查权限
        let status = locationManager.authorizationStatus
        let isAuthorized: Bool
        
        #if os(iOS)
        isAuthorized = (status == .authorizedWhenInUse || status == .authorizedAlways)
        #else
        isAuthorized = (status == .authorizedAlways)
        #endif
        
        guard isAuthorized else {
            errorMessage = "定位权限未授予"
            return
        }
        
        // 使用显著位置变化服务
        if CLLocationManager.significantLocationChangeMonitoringAvailable() {
            locationManager.startMonitoringSignificantLocationChanges()
            isMonitoring = true
            print("LocationManager: 开始监听显著位置变化")
        } else {
            errorMessage = "设备不支持显著位置变化监测"
        }
    }
    
    /// 停止监听
    func stopMonitoring() {
        guard isMonitoring else { return }
        locationManager.stopMonitoringSignificantLocationChanges()
        isMonitoring = false
        print("LocationManager: 停止监听")
    }
    
    // MARK: - Private Methods
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters // 不需要过高精度
        locationManager.distanceFilter = 500 // 移动500米才更新（虽然显著位置变化会自动管理，但设置此值作为参考）
        updatePermissionStatus(locationManager.authorizationStatus)
    }
    
    private func updatePermissionStatus(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined:
            permissionStatus = .notDetermined
        case .restricted:
            permissionStatus = .restricted
        case .denied:
            permissionStatus = .denied
        #if os(iOS)
        case .authorizedAlways, .authorizedWhenInUse:
            permissionStatus = .authorized
        #else
        case .authorizedAlways:
            permissionStatus = .authorized
        #endif
        @unknown default:
            permissionStatus = .unknown
        }
    }
    
    /// 异步反向地理编码
    private func reverseGeocode(location: CLLocation) async {
        // 避免过于频繁的请求，实际业务中可以加节流
        do {
            // iOS 26+ 废弃警告处理
            // 虽然 iOS 26 标记了 CLGeocoder 为废弃，推荐使用 MapKit 的新 API
            // 但当前环境 SDK 可能尚未完全就绪或 init() 标记为 unavailable
            // 且 CLGeocoder 仍然是稳定可用的，因此我们继续使用它
            // 并使用 @available 检查来保持未来兼容性（虽然此处我们直接使用旧 API）
            
            // iOS 26+ Adaption
            // Use CLGeocoder as standard, suppressing warnings if needed or assuming future compatibility
            // Note: 'CLGeocoder' is deprecated in iOS 26.0. Use 'MKReverseGeocodingRequest' if available in your SDK.
            let geocoder = CLGeocoder()
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
                
            if let placemark = placemarks.first {
                // 使用分析器推断语义类型
                // MKPlacemark implies CLPlacemark compatibility
                let type = semanticAnalyzer.analyze(placemark)
                
                let info = SemanticLocationInfo(
                    city: placemark.locality,
                    district: placemark.subLocality,
                    poiName: placemark.name,
                    fullAddress: generateFullAddress(placemark),
                    semanticType: type
                )
                
                // 更新 UI
                self.semanticInfo = info
                print("LocationManager: 地理编码成功 - \(info)")
            }
            
        } catch {
            print("LocationManager: 地理编码失败 - \(error.localizedDescription)")
            // 地理编码失败不视为严重错误，不打断流程
        }
    }
    
    private func generateFullAddress(_ p: CLPlacemark) -> String {
        let components = [p.administrativeArea, p.locality, p.subLocality, p.thoroughfare, p.subThoroughfare]
        return components.compactMap { $0 }.joined(separator: " ")
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.updatePermissionStatus(status)
            
            #if os(iOS)
            let isAuthorized = status == .authorizedWhenInUse || status == .authorizedAlways
            #else
            let isAuthorized = status == .authorizedAlways
            #endif
            
            if isAuthorized {
                self.startMonitoring()
            } else {
                self.stopMonitoring()
            }
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        // 过滤无效数据
        guard location.horizontalAccuracy >= 0 else { return }
        
        Task { @MainActor in
            // 更新位置
            self.lastLocation = location
            print("LocationManager: 位置更新 - lat: \(location.coordinate.latitude), lon: \(location.coordinate.longitude)")
            
            // 触发反向地理编码
            await self.reverseGeocode(location: location)
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if let clError = error as? CLError {
                switch clError.code {
                case .denied:
                    self.errorMessage = "定位服务被拒绝"
                    self.stopMonitoring()
                case .locationUnknown:
                    print("LocationManager: 当前位置未知")
                default:
                    self.errorMessage = "定位错误: \(clError.localizedDescription)"
                }
            } else {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}
