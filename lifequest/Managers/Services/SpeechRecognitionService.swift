// MARK: - SpeechRecognitionService.swift
import Foundation
import Speech
import AVFoundation
import SwiftUI

/// 语音识别服务 - 封装系统Speech框架，提供语音转文字功能
@Observable
final class SpeechRecognitionService {
    static let shared = SpeechRecognitionService()
    
    // MARK: - Properties
    private let recognizer: SFSpeechRecognizer?
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    
    // MARK: - Published Properties
    var isRecording: Bool = false
    var transcript: String = ""
    var errorMessage: String?
    var authorizationStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    
    // MARK: - Callbacks
    var onTranscriptUpdate: ((String) -> Void)?
    var onError: ((Error) -> Void)?
    var onRecordingStateChange: ((Bool) -> Void)?
    
    // MARK: - Initialization
    private init() {
        // 创建中文语音识别器
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    }
    
    // MARK: - Authorization
    
    /// 请求语音识别权限
    func requestAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                Task { @MainActor in
                    self.authorizationStatus = status
                }
                continuation.resume(returning: status)
            }
        }
    }
    
    /// 检查授权状态
    func checkAuthorizationStatus() {
        authorizationStatus = SFSpeechRecognizer.authorizationStatus()
    }
    
    // MARK: - Recording Control
    
    /// 开始录音并识别
    func startRecording() throws {
        // 检查权限
        guard authorizationStatus == .authorized else {
            throw SpeechRecognitionError.permissionDenied
        }
        
        // 检查识别器是否可用
        guard let recognizer = recognizer, recognizer.isAvailable else {
            throw SpeechRecognitionError.recognizerNotAvailable
        }
        
        // 如果正在录音，先停止
        if isRecording {
            stopRecording()
        }
        
        // 配置音频会话
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        
        // 创建识别请求
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw SpeechRecognitionError.requestCreationFailed
        }
        
        // 配置识别请求
        recognitionRequest.shouldReportPartialResults = true
        recognitionRequest.addsPunctuation = true
        
        // 设置语音识别任务
        recognitionTask = recognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }
            
            if let result = result {
                let transcribedText = result.bestTranscription.formattedString
                Task { @MainActor in
                    self.transcript = transcribedText
                    self.onTranscriptUpdate?(transcribedText)
                }
            }
            
            if let error = error {
                Task { @MainActor in
                    self.errorMessage = error.localizedDescription
                    self.onError?(error)
                    self.stopRecording()
                }
            }
        }
        
        // 配置音频输入
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            self.recognitionRequest?.append(buffer)
        }
        
        // 启动音频引擎
        try audioEngine.start()
        
        Task { @MainActor in
            self.isRecording = true
            self.onRecordingStateChange?(true)
        }
    }
    
    /// 停止录音
    func stopRecording() {
        // 停止音频引擎
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        
        // 结束识别请求
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        // 取消识别任务
        recognitionTask?.cancel()
        recognitionTask = nil
        
        // 重置音频会话
        try? AVAudioSession.sharedInstance().setActive(false)
        
        Task { @MainActor in
            self.isRecording = false
            self.onRecordingStateChange?(false)
        }
    }
    
    /// 重置识别结果
    func resetTranscript() {
        transcript = ""
        errorMessage = nil
    }
    
    deinit {
        stopRecording()
    }
}

// MARK: - Error Handling
extension SpeechRecognitionService {
    enum SpeechRecognitionError: LocalizedError {
        case permissionDenied
        case recognizerNotAvailable
        case requestCreationFailed
        case audioEngineError(Error)
        
        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "语音识别权限被拒绝，请在设置中开启权限"
            case .recognizerNotAvailable:
                return "语音识别服务不可用"
            case .requestCreationFailed:
                return "无法创建语音识别请求"
            case .audioEngineError(let error):
                return "音频引擎错误: \(error.localizedDescription)"
            }
        }
    }
}
