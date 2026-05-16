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
    @State private var showPhotoCapture = false
    @State private var showSpeechRecognition = false

    init(task: ActiveTask) {
        self._coordinator = State(initialValue: TaskCompletionCoordinator(task: task))
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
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

                        ZStack(alignment: .topLeading) {
                            if coordinator.summaryText.isEmpty {
                                Text("记录你的任务完成情况、收获、感想...")
                                    .font(.callout)
                                    .foregroundColor(.gray)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                            }

                            TextEditor(text: $coordinator.summaryText)
                                .frame(minHeight: 120)
                                .padding(8)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color(.systemGray4), lineWidth: 1)
                                )
                        }
                    }
                    .padding(.horizontal)

                    // 操作按钮行 - 语音和拍照
                    HStack(spacing: 16) {
                        // 语音输入按钮
                        Button(action: {
                            showSpeechRecognition = true
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "mic.fill")
                                    .font(.system(size: 16, weight: .medium))
                                Text("语音输入")
                                    .font(.system(size: 15, weight: .medium))
                            }
                            .foregroundColor(.white)
                            .padding(.vertical, 14)
                            .frame(maxWidth: .infinity)
                            .background(
                                LinearGradient(
                                    colors: [Color.purple.opacity(0.8), Color.purple.opacity(0.6)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(PlainButtonStyle())

                        // 拍照按钮
                        Button(action: {
                            showPhotoCapture = true
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 16, weight: .medium))
                                Text("拍照记录")
                                    .font(.system(size: 15, weight: .medium))
                            }
                            .foregroundColor(.white)
                            .padding(.vertical, 14)
                            .frame(maxWidth: .infinity)
                            .background(
                                LinearGradient(
                                    colors: [Color.blue.opacity(0.8), Color.blue.opacity(0.6)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal)

                    // 已拍照片预览
                    if !coordinator.photos.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("已拍摄照片")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text("(\(coordinator.photos.count))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(coordinator.photos.indices, id: \.self) { index in
                                        photoThumbnail(at: index)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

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
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
                    .disabled(coordinator.isSaving)
                }
                .padding(.bottom, 20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        showCancelAlert = true
                    }
                }
            }
            .sheet(isPresented: $showPhotoCapture) {
                PhotoCaptureSheet { photoData in
                    coordinator.addPhoto(photoData)
                }
            }
            .sheet(isPresented: $showSpeechRecognition) {
                SpeechRecognitionSheet { transcript in
                    coordinator.addVoiceTranscript(transcript)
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

    // MARK: - Photo Thumbnail

    private func photoThumbnail(at index: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            if let image = UIImage(data: coordinator.photos[index]) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 80, height: 80)
            }

            Button(action: {
                coordinator.removePhoto(at: index)
            }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.white)
                    .background(Circle().fill(Color.black.opacity(0.6)))
            }
            .offset(x: 4, y: -4)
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
