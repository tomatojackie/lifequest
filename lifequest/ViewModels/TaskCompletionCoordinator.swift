// MARK: - TaskCompletionCoordinator.swift
import Foundation
import SwiftData
import Observation

/// 任务完成协调器 - 管理任务完成流程的状态和业务逻辑
@Observable
final class TaskCompletionCoordinator {
    // MARK: - Properties
    var task: ActiveTask
    var summaryText: String = ""
    var isRecording: Bool = false
    var photos: [Data] = []
    var showPhotoCapture: Bool = false
    var showSpeechRecognition: Bool = false
    var isSaving: Bool = false
    var showError: Bool = false
    var errorMessage: String?
    
    // MARK: - Services
    private let speechService = SpeechRecognitionService.shared
    private let photoService = PhotoCaptureService.shared
    private let gitService = GitIntegrationService.shared
    
    // MARK: - Callbacks
    var onTaskCompleted: (() -> Void)?
    var onCancelled: (() -> Void)?
    
    // MARK: - Initialization
    init(task: ActiveTask) {
        self.task = task
        // 注意：不在这里设置 speechService.onTranscriptUpdate
        // 这个回调应该由 SpeechRecognitionView 来管理
        // 以避免冲突和确保正确的生命周期管理
    }
    
    // MARK: - Actions
    
    /// 添加照片到任务
    func addPhoto(_ photoData: Data) {
        guard photos.count < 10 else {
            errorMessage = "最多只能添加10张照片"
            showError = true
            return
        }
        
        photos.append(photoData)
    }
    
    /// 移除照片
    func removePhoto(at index: Int) {
        guard index < photos.count else { return }
        photos.remove(at: index)
    }
    
    /// 添加语音转文字结果到总结
    func addVoiceTranscript(_ transcript: String) {
        if summaryText.isEmpty {
            summaryText = transcript
        } else {
            summaryText += "\n" + transcript
        }
    }
    
    /// 开始语音识别
    func startVoiceRecognition() {
        do {
            try speechService.startRecording()
            isRecording = true
            showSpeechRecognition = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    /// 停止语音识别
    func stopVoiceRecognition() {
        speechService.stopRecording()
        isRecording = false
    }
    
    /// 保存任务总结并完成
    func completeTask() async {
        guard !isSaving else { return }
        
        isSaving = true
        
        // 1. 更新任务状态
        task.isCompleted = true
        task.completedAt = Date()
        task.recordingText = summaryText.isEmpty ? nil : summaryText
        task.completionPhotos = photos
        
        // 2. 捕捉完成时的环境信息
        let context = ContextMonitor.shared.currentContext
        task.completedLocation = context.city
        task.completedWeather = context.weatherCondition.rawValue
        
        // 3. Git提交（异步）
        do {
            try await gitService.commitTask(task)
        } catch {
            print("Git commit failed: \(error.localizedDescription)")
            // Git提交失败不阻止任务完成，只记录错误
        }
        
        // 4. 完成保存
        isSaving = false
        
        // 5. 回调
        onTaskCompleted?()
    }
    
    /// 取消完成流程
    func cancelCompletion() {
        // 停止语音识别
        if isRecording {
            stopVoiceRecognition()
        }
        
        onCancelled?()
    }
    
    deinit {
        // 停止语音识别（如果正在录音）
        // 注意：不清除 speechService.onTranscriptUpdate 和 speechService.onError
        // 因为这些回调应该由 SpeechRecognitionView 管理，而非 Coordinator
        // 清除别人设置的回调会导致 Bug
        if speechService.isRecording {
            speechService.stopRecording()
        }
    }
}
