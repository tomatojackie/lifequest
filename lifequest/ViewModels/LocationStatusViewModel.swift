// MARK: - LocationStatusViewModel.swift
import SwiftUI
import CoreLocation
import Observation

/// 调试用：位置状态视图模型
/// 仅用于开发阶段验证 LocationManager 功能
@MainActor
@Observable
final class LocationStatusViewModel {
    private let locationManager = LocationManager()
    
    var latitude: String = "-"
    var longitude: String = "-"
    var accuracy: String = "-"
    var address: String = "等待定位..."
    var permissionStatusText: String = "未知"
    var statusColor: Color = .gray
    
    // 观察 LocationManager 的变化
    // 由于 LocationManager 是 ObservableObject，我们需要手动桥接更新
    // 或者在 View 层直接使用 @StateObject 注入 LocationManager
    // 这里为了演示 ViewModel 模式，我们做一个简单的封装
    
    init() {
        // 注意：在实际 SwiftUI View 中建议直接使用 LocationManager
        // 这里只是为了演示逻辑分层
    }
}
