// MARK: - iCloudSyncService.swift
import Foundation
import SwiftData
import CloudKit
import SwiftUI

/// iCloud同步服务 - 处理SwiftData与iCloud的同步
@Observable
final class ICloudSyncService {
    static let shared = ICloudSyncService()
    
    // MARK: - Properties
    private let containerIdentifier = "iCloud.com.lifequest.app" // 需要替换为实际的容器标识符
    
    // MARK: - Published Properties
    var isSyncing: Bool = false
    var lastSyncDate: Date?
    var syncError: String?
    var isiCloudAvailable: Bool = false
    
    // MARK: - Initialization
    private init() {
        checkiCloudAvailability()
    }
    
    // MARK: - Public Methods
    
    /// 检查iCloud可用性
    func checkiCloudAvailability() {
        CKContainer(identifier: containerIdentifier).accountStatus { [weak self] status, error in
            guard let self = self else { return }
            Task { @MainActor in
                switch status {
                case .available:
                    self.isiCloudAvailable = true
                    self.syncError = nil
                case .noAccount:
                    self.isiCloudAvailable = false
                    self.syncError = "未登录iCloud账户，请在设置中登录"
                case .restricted:
                    self.isiCloudAvailable = false
                    self.syncError = "iCloud账户受限"
                case .couldNotDetermine:
                    self.isiCloudAvailable = false
                    self.syncError = "无法确定iCloud状态"
                case .temporarilyUnavailable:
                    self.isiCloudAvailable = false
                    self.syncError = "iCloud暂时不可用，请稍后重试"
                @unknown default:
                    self.isiCloudAvailable = false
                    self.syncError = "未知错误"
                }
            }
        }
    }
    
    /// 同步任务照片到iCloud
    /// - Parameter task: 需要同步的任务
    func syncTaskPhotos(for task: ActiveTask) {
        guard isiCloudAvailable else {
            syncError = "iCloud不可用"
            return
        }
        
        isSyncing = true
        
        // SwiftData + CloudKit 会自动同步
        // 这里只需要确保数据已保存到上下文
        // SwiftData会自动将数据同步到iCloud
        
        // 模拟同步延迟
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.isSyncing = false
            self?.lastSyncDate = Date()
        }
    }
    
    /// 手动触发iCloud同步（如果需要）
    /// 注意：使用SwiftData + CloudKit，同步是自动的
    func triggerManualSync() {
        guard isiCloudAvailable else {
            syncError = "iCloud不可用"
            return
        }
        
        isSyncing = true
        
        // 对于SwiftData + CloudKit，不需要手动触发同步
        // 数据会在保存ModelContext时自动同步
        // 这里只是更新状态
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isSyncing = false
            self?.lastSyncDate = Date()
        }
    }
    
    /// 监听SwiftData变化并触发同步
    /// 注意：使用 @Query 或 modelContext 的变化会自动触发 CloudKit 同步
    func observeModelContextChanges() {
        // SwiftData + CloudKit 会自动处理同步
        // 无需手动监听
    }
    
    // MARK: - Error Handling
    
    /// 处理iCloud同步错误，返回用户友好的错误信息
    func handleSyncError(_ error: Error) -> String {
        if let ckError = error as? CKError {
            switch ckError.errorCode {
            case CKError.Code.notAuthenticated.rawValue:
                return "未找到iCloud账户"
            case CKError.networkUnavailable.rawValue:
                return "网络不可用，请检查网络连接"
            case CKError.quotaExceeded.rawValue:
                return "iCloud存储空间不足"
            case CKError.serverRecordChanged.rawValue:
                return "服务器数据已更改，请刷新后重试"
            default:
                return "同步失败: \(ckError.localizedDescription)"
            }
        }
        return "同步失败: \(error.localizedDescription)"
    }
}

// MARK: - SwiftUI Integration
extension ICloudSyncService {
    /// 显示同步状态的视图修饰符
    func syncStatusView() -> some View {
        Group {
            if isSyncing {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("同步中...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else if let error = syncError {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else if let lastSync = lastSyncDate {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("最后同步: \(lastSync.formatted(date: .omitted, time: .shortened))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}
