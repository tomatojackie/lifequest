// MARK: - AudioRecordingService.swift
import Foundation
import AVFoundation
import Observation

/// 音频录制服务 - 直接录制音频文件（不转文字）
@Observable
final class AudioRecordingService {
    static let shared = AudioRecordingService()
    
    // MARK: - Properties
    private var audioRecorder: AVAudioRecorder?
    private var audioPlayer: AVAudioPlayer?
    private var recordingURL: URL?
    
    var isRecording: Bool = false
    var isPlaying: Bool = false
    var recordedDuration: TimeInterval = 0
    var currentPlaybackTime: TimeInterval = 0
    var errorMessage: String?
    
    // MARK: - Timer for duration tracking
    private var durationTimer: Timer?
    private var playbackTimer: Timer?
    private var playerDelegate = AudioPlayerDelegateHelper()
    
    private init() {}
    
    // MARK: - Recording Control
    
    /// 开始录音
    func startRecording() throws {
        // 如果正在播放，先停止
        stopPlayback()
        
        // 配置音频会话
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try audioSession.setActive(true)
        
        // 创建录音文件URL
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "recording_\(UUID().uuidString).m4a"
        let url = tempDir.appendingPathComponent(fileName)
        recordingURL = url
        
        // 配置录音设置
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        // 创建录音器
        audioRecorder = try AVAudioRecorder(url: url, settings: settings)
        audioRecorder?.prepareToRecord()
        
        guard audioRecorder?.record() == true else {
            throw AudioRecordingError.failedToStart
        }
        
        isRecording = true
        recordedDuration = 0
        
        // 启动计时器更新录音时长
        durationTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let recorder = self.audioRecorder else { return }
            Task { @MainActor in
                self.recordedDuration = recorder.currentTime
            }
        }
    }
    
    /// 停止录音并返回音频数据
    @discardableResult
    func stopRecording() -> Data? {
        guard let recorder = audioRecorder, recorder.isRecording else {
            cleanupRecording()
            return nil
        }
        
        recorder.stop()
        isRecording = false
        durationTimer?.invalidate()
        durationTimer = nil
        
        let finalDuration = recorder.currentTime
        recordedDuration = finalDuration
        
        // 读取录音数据
        var audioData: Data?
        if let url = recordingURL, finalDuration > 0.5 {
            audioData = try? Data(contentsOf: url)
        }
        
        // 清理录音器但保留URL以便后续获取数据
        audioRecorder = nil
        
        // 重置音频会话
        try? AVAudioSession.sharedInstance().setActive(false)
        
        return audioData
    }
    
    /// 获取当前录音数据
    func getRecordedData() -> Data? {
        guard let url = recordingURL else { return nil }
        return try? Data(contentsOf: url)
    }
    
    /// 清理录音状态（不保留文件）
    func discardRecording() {
        cleanupRecording()
    }
    
    // MARK: - Playback Control
    
    /// 播放录制的音频
    func playRecordedAudio(data: Data) {
        stopPlayback()
        
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .default)
            try audioSession.setActive(true)
            
            audioPlayer = try AVAudioPlayer(data: data)
            playerDelegate.service = self
            audioPlayer?.delegate = playerDelegate
            audioPlayer?.prepareToPlay()
            
            guard audioPlayer?.play() == true else {
                errorMessage = "无法播放音频"
                return
            }
            
            isPlaying = true
            currentPlaybackTime = 0
            
            playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                guard let self = self, let player = self.audioPlayer else { return }
                Task { @MainActor in
                    self.currentPlaybackTime = player.currentTime
                }
            }
        } catch {
            errorMessage = "播放失败: \(error.localizedDescription)"
        }
    }
    
    /// 停止播放
    func stopPlayback() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        currentPlaybackTime = 0
        playbackTimer?.invalidate()
        playbackTimer = nil
    }
    
    // MARK: - Private Helpers
    
    private func cleanupRecording() {
        audioRecorder?.stop()
        audioRecorder = nil
        durationTimer?.invalidate()
        durationTimer = nil
        isRecording = false
        recordedDuration = 0
        
        // 删除临时文件
        if let url = recordingURL {
            try? FileManager.default.removeItem(at: url)
            recordingURL = nil
        }
        
        try? AVAudioSession.sharedInstance().setActive(false)
    }
    
    /// 格式化时长为 mm:ss
    static func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - AVAudioPlayerDelegate Helper
private class AudioPlayerDelegateHelper: NSObject, AVAudioPlayerDelegate {
    weak var service: AudioRecordingService?
    
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.service?.handlePlaybackFinished()
        }
    }
}

extension AudioRecordingService {
    func handlePlaybackFinished() {
        self.isPlaying = false
        self.currentPlaybackTime = 0
        self.playbackTimer?.invalidate()
        self.playbackTimer = nil
        self.audioPlayer = nil
        
        // 重置音频会话
        try? AVAudioSession.sharedInstance().setActive(false)
    }
}

// MARK: - Error Handling
extension AudioRecordingService {
    enum AudioRecordingError: LocalizedError {
        case failedToStart
        case permissionDenied
        case fileCreationFailed
        
        var errorDescription: String? {
            switch self {
            case .failedToStart:
                return "无法启动录音"
            case .permissionDenied:
                return "麦克风权限被拒绝"
            case .fileCreationFailed:
                return "无法创建录音文件"
            }
        }
    }
}
