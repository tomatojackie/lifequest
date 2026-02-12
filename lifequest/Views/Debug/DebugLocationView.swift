// MARK: - DebugLocationView.swift
import SwiftUI
import CoreLocation

/// 调试组件：位置状态监控面板
/// 用于验证环境感知系统的定位功能
struct DebugLocationView: View {
    @State private var locationManager = LocationManager()
    
    var body: some View {
        VStack(spacing: 20) {
            Text("📍 环境感知系统调试")
                .font(.headline)
                .padding(.top)
            
            // 权限状态
            HStack {
                Text("权限状态:")
                Spacer()
                statusBadge
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
            
            // 坐标信息
            if let location = locationManager.lastLocation {
                VStack(alignment: .leading, spacing: 10) {
                    Text("纬度: \(location.coordinate.latitude)")
                    Text("经度: \(location.coordinate.longitude)")
                    Text("精度: ±\(String(format: "%.1f", location.horizontalAccuracy))米")
                    Text("时间: \(location.timestamp.formatted(date: .omitted, time: .standard))")
                }
                .font(.system(.body, design: .monospaced))
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(10)
            } else {
                Text("等待位置更新...")
                    .foregroundStyle(.secondary)
                    .padding()
            }
            
            // 语义信息
            if let semantic = locationManager.semanticInfo {
                VStack(alignment: .leading, spacing: 5) {
                    Text("语义上下文").font(.caption).foregroundStyle(.gray)
                    Text("城市: \(semantic.city ?? "-")")
                    Text("区域: \(semantic.district ?? "-")")
                    Text("POI: \(semantic.poiName ?? "-")")
                    Divider()
                    Text(semantic.fullAddress ?? "")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.1))
                .cornerRadius(10)
            }
            
            // 操作按钮
            HStack(spacing: 20) {
                Button("请求权限") {
                    locationManager.requestPermission()
                }
                .buttonStyle(.bordered)
                
                if locationManager.permissionStatus == .authorized {
                    Button("开始监听") {
                        locationManager.startMonitoring()
                    }
                    .buttonStyle(.borderedProminent)
                    
                    Button("停止") {
                        locationManager.stopMonitoring()
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
            }
            
            if let error = locationManager.errorMessage {
                Text("Error: \(error)")
                    .foregroundStyle(.red)
                    .font(.caption)
            }
            
            Spacer()
        }
        .padding()
        .onAppear {
            locationManager.requestPermission()
        }
    }
    
    private var statusBadge: some View {
        Text(statusText)
            .font(.caption)
            .fontWeight(.bold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor)
            .foregroundStyle(.white)
            .clipShape(Capsule())
    }
    
    private var statusText: String {
        switch locationManager.permissionStatus {
        case .notDetermined: return "未决定"
        case .restricted: return "受限"
        case .denied: return "已拒绝"
        case .authorized: return "已授权"
        case .unknown: return "未知"
        }
    }
    
    private var statusColor: Color {
        switch locationManager.permissionStatus {
        case .authorized: return .green
        case .denied, .restricted: return .red
        case .notDetermined: return .orange
        default: return .gray
        }
    }
}
