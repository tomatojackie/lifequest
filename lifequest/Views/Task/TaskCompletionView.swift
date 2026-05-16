// MARK: - TaskCompletionView.swift
import SwiftUI
import SwiftData

/// 任务完成总结界面 - 显示任务标题、总结输入框、语音和拍照按钮
struct TaskCompletionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var coordinator: TaskCompletionCoordinator
    
    @State private var showCancelAlert = false
    @State private var showSaveSuccess = false
    
    init(task: ActiveTask) {
        self._coordinator = State(initialValue: TaskCompletionCoordinator(task: task))
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // 任务标题
                VStack(spacing: 8) {
                    Text("完成任务")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text(coordinator.task.title)
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.top)
                
                // 总结输入框
                VStack(alignment: .leading, spacing: 8) {
                    Text("任务总结")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    TextEditor(text: $coordinator.summaryText)
                        .frame(minHeight: 120)
                        .padding(8)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                    
                    if coordinator.summaryText.isEmpty {
                        Text("记录你的任务完成情况、收获、感想...")
                            .font(.callout)
                            .foregroundColor(.gray)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .offset(y: -100) // Overlap with TextEditor
                    }
                }
                .padding(.horizontal)
                
                // 语音识别组件
                VStack(alignment: .leading, spacing: 8) {
                    Text("语音输入")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    SpeechRecognitionView { transcript in
                        coordinator.addVoiceTranscript(transcript)
                    }
                }
                .padding(.horizontal)
                
                // 拍照组件
                VStack(alignment: .leading, spacing: 8) {
                    Text("任务照片")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    PhotoCaptureView { photoData in
                        coordinator.addPhoto(photoData)
                    }
                }
                .padding(.horizontal)
                
                Spacer()
                
                // 完成按钮
                Button(action: saveAndComplete) {
                    if coordinator.isSaving {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("保存并完成")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [.purple, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
                .padding(.horizontal)
                .disabled(coordinator.isSaving)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        showCancelAlert = true
                    }
                }
            }
            .alert("取消完成", isPresented: $showCancelAlert) {
                Button("继续完成", role: .cancel) { }
                Button("放弃", role: .destructive) {
                    coordinator.cancelCompletion()
                    dismiss()
                }
            } message: {
                Text("确定要放弃完成任务吗？任务将保持在未完成状态。")
            }
            .alert("错误", isPresented: $coordinator.showError) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(coordinator.errorMessage ?? "未知错误")
            }
            .alert("完成成功", isPresented: $showSaveSuccess) {
                Button("确定", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("任务已完成！获得 \(coordinator.task.xpReward) XP")
            }
        }
    }
    
    // MARK: - Actions
    
    private func saveAndComplete() {
        Task {
            await coordinator.completeTask()
            
            // 保存SwiftData上下文
            do {
                try modelContext.save()
                showSaveSuccess = true
            } catch {
                coordinator.errorMessage = "保存失败: \(error.localizedDescription)"
                coordinator.showError = true
            }
        }
    }
}

// MARK: - Preview
#Preview {
    let container = try! ModelContainer(
        for: ActiveTask.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    
    let task = ActiveTask.mock
    container.mainContext.insert(task)
    
    return TaskCompletionView(task: task)
        .modelContainer(container)
}
