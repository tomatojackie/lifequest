// MARK: - SpeechRecognitionView.swift
import SwiftUI
import Speech

/// 语音识别视图组件 - 可重用的SwiftUI视图，处理语音识别交互
struct SpeechRecognitionView: View {
    // 注意：不使用 private，因为 .onDisappear 修饰符需要访问此属性
    let speechService = SpeechRecognitionService.shared
    @State private var showPermissionAlert = false
    
    var onTranscriptReceived: ((String) -> Void)?
    
    var body: some View {
        VStack(spacing: 16) {
            // 语音识别按钮
            Button(action: toggleRecording) {
                ZStack {
                    // 背景圆圈
                    Circle()
                        .fill(speechService.isRecording ? 
                               LinearGradient(colors: [.red.opacity(0.3), .orange.opacity(0.3)], 
                                              startPoint: .topLeading, 
                                              endPoint: .bottomTrailing) :
                               LinearGradient(colors: [.blue.opacity(0.3), .purple.opacity(0.3)], 
                                              startPoint: .topLeading, 
                                              endPoint: .bottomTrailing))
                        .frame(width: 80, height: 80)
                        .scaleEffect(speechService.isRecording ? 1.1 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: speechService.isRecording)
                    
                    // 麦克风图标
                    Image(systemName: speechService.isRecording ? "mic.fill" : "mic")
                        .font(.system(size: 32))
                        .foregroundColor(speechService.isRecording ? .red : .blue)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            // 状态文本
            if speechService.isRecording {
                Text("正在聆听...")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .transition(.opacity)
            }
            
            // 识别结果显示
            if !speechService.transcript.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("识别结果：")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(speechService.transcript)
                        .font(.body)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                }
                .padding(.horizontal)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            
            // 错误提示
            if let errorMessage = speechService.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: speechService.isRecording)
        .animation(.easeInOut(duration: 0.3), value: speechService.transcript)
        .alert("需要语音识别权限", isPresented: $showPermissionAlert) {
            Button("去设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("取消", role: .cancel) { }
        } message: {
            Text("请在设置中开启语音识别权限，以便将语音转为文字")
        }
        .onDisappear {
            // 视图消失时清理：停止录音并清除回调
            // 这样可以避免回调被意外保留在全局单例中
            if speechService.isRecording {
                speechService.stopRecording()
            }
            speechService.onTranscriptUpdate = nil
            speechService.onError = nil
        }
        .task {
            // 检查权限状态
            speechService.checkAuthorizationStatus()
        }
    }
    
    // MARK: - Actions
    
    private func toggleRecording() {
        if speechService.isRecording {
            // 停止录音
            speechService.stopRecording()
        } else {
            // 开始录音
            startRecording()
        }
    }
    
    private func startRecording() {
        // 检查权限
        switch speechService.authorizationStatus {
        case .authorized:
            do {
                try speechService.startRecording()
                // 设置回调
                speechService.onTranscriptUpdate = { transcript in
                    onTranscriptReceived?(transcript)
                }
            } catch {
                print("Failed to start recording: \(error.localizedDescription)")
            }
            
        case .notDetermined:
            // 请求权限
            Task {
                let status = await speechService.requestAuthorization()
                if status == .authorized {
                    await MainActor.run {
                        do {
                            try speechService.startRecording()
                            speechService.onTranscriptUpdate = { transcript in
                                onTranscriptReceived?(transcript)
                            }
                        } catch {
                            print("Failed to start recording: \(error.localizedDescription)")
                        }
                    }
                }
            }
            
        case .denied, .restricted:
            showPermissionAlert = true
            
        @unknown default:
            showPermissionAlert = true
        }
    }
}

// MARK: - Preview
#Preview {
    SpeechRecognitionView { transcript in
        print("Received transcript: \(transcript)")
    }
    .padding()
}
