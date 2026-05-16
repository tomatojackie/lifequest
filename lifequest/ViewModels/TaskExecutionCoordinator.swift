// MARK: - TaskExecutionCoordinator.swift
import Foundation
import SwiftData
import Observation
import Combine

/// 任务执行协调器 - 管理任务执行流程的状态和业务逻辑
@Observable
final class TaskExecutionCoordinator {
    // MARK: - Properties
    var task: ActiveTask
    var isTimerRunning: Bool = false
    var photos: [Data] = []
    var elapsedTime: TimeInterval = 0
    var showError: Bool = false
    var errorMessage: String?
    
    // MARK: - Timer
    private var timer: Timer?
    private var lastStartDate: Date?
    
    // MARK: - Services
    private let photoService = PhotoCaptureService.shared
    private let iCloudService = ICloudSyncService.shared
    
    // MARK: - Callbacks
    var onTaskCompleted: (() -> Void)?
    var onTaskPaused: (() -> Void)?
    var onTaskResumed: (() -> Void)?
    
    // MARK: - Computed Properties
    
    var formattedElapsedTime: String {
        let hours = Int(elapsedTime) / 3600
        let minutes = Int(elapsedTime) % 3600 / 60
        let seconds = Int(elapsedTime) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    var progress: Double {
        guard task.duration > 0 else { return 0 }
        return min(elapsedTime / task.duration, 1.0)
    }
    
    // MARK: - Initialization
    init(task: ActiveTask) {
        self.task = task
        self.elapsedTime = task.accumulatedTime
        
        // 如果任务已经开始但没完成，恢复计时器状态
        if task.startedAt != nil && !task.isCompleted {
            // 不自动启动计时器，等待用户操作
        }
    }
    
    // MARK: - Timer Control
    
    /// 开始计时
    func startTimer() {
        guard !isTimerRunning else { return }
        
        isTimerRunning = true
        lastStartDate = Date()
        
        // 如果是第一次开始，记录firstStartedAt
        if task.firstStartedAt == nil {
            task.firstStartedAt = Date()
        }
        
        // 启动计时器（每秒更新）
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateElapsedTime()
        }
        
        onTaskResumed?()
    }
    
    /// 暂停计时
    func pauseTimer() {
        guard isTimerRunning else { return }
        
        isTimerRunning = false
        
        // 累加已用时间
        if let startDate = lastStartDate {
            let sessionTime = Date().timeIntervalSince(startDate)
            task.accumulatedTime += sessionTime
            elapsedTime = task.accumulatedTime
        }
        
        // 停止计时器
        timer?.invalidate()
        timer = nil
        lastStartDate = nil
        
        // 保存任务状态
        task.startedAt = nil
        
        onTaskPaused?()
    }
    
    /// 切换计时状态
    func toggleTimer() {
        if isTimerRunning {
            pauseTimer()
        } else {
            startTimer()
        }
    }
    
    // MARK: - Photo Management
    
    /// 添加照片
    func addPhoto(_ photoData: Data) {
        guard photos.count < 10 else {
            errorMessage = "最多只能添加10张照片"
            showError = true
            return
        }
        
        photos.append(photoData)
        task.executionPhotos.append(photoData)
        
        // 触发iCloud同步
        iCloudService.syncTaskPhotos(for: task)
        
        // 注意：SwiftData 会自动保存 changes，但如果有 modelContext 引用，可以显式保存
        // 这部分由 View 层负责，通过 @Environment(\.modelContext) 访问
    }
    
    /// 移除照片
    func removePhoto(at index: Int) {
        guard index < photos.count else { return }
        let removed = photos.remove(at: index)

        // 通过数据内容匹配来移除 task.executionPhotos 中的对应项，
        // 避免 photos 和 task.executionPhotos 不同步时索引错位
        if let taskIndex = task.executionPhotos.firstIndex(of: removed) {
            task.executionPhotos.remove(at: taskIndex)
        }
    }
    
    // MARK: - Task Completion
    
    /// 完成任务
    func completeTask() {
        // 如果计时器在运行，先暂停
        if isTimerRunning {
            pauseTimer()
        }
        
        onTaskCompleted?()
    }
    
    // MARK: - Private Methods
    
    private func updateElapsedTime() {
        guard let startDate = lastStartDate else { return }
        
        let sessionTime = Date().timeIntervalSince(startDate)
        elapsedTime = task.accumulatedTime + sessionTime
        
        // 更新任务的startedAt（用于持久化恢复）
        task.startedAt = startDate
    }
    
    deinit {
        // Timer is not Sendable; force-invalidate synchronously in deinit
        // to avoid capturing it in a @Sendable closure.
        timer?.invalidate()
    }
}
