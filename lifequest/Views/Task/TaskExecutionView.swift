// MARK: - TaskExecutionView.swift
import SwiftUI
import SwiftData

/// 任务执行界面 - 显示计时器、建议列表、拍照按钮、暂停/继续按钮
struct TaskExecutionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var coordinator: TaskExecutionCoordinator
    @State private var showCompleteAlert = false
    @State private var showCancelAlert = false
    @State private var showPhotoCapture = false

    init(task: ActiveTask) {
        self._coordinator = State(initialValue: TaskExecutionCoordinator(task: task))
    }

    var body: some View {
        VStack(spacing: 0) {
            // 顶部任务标题和计时器
            VStack(spacing: 16) {
                Text(coordinator.task.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                // 大型计时器显示
                ZStack {
                    // 进度环
                    Circle()
                        .stroke(Color.gray.opacity(0.2), lineWidth: 8)
                        .frame(width: 200, height: 200)

                    Circle()
                        .trim(from: 0, to: coordinator.progress)
                        .stroke(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 200, height: 200)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1.0), value: coordinator.progress)

                    // 时间文本
                    VStack(spacing: 4) {
                        Text(coordinator.formattedElapsedTime)
                            .font(.system(size: 48, weight: .light, design: .monospaced))
                            .foregroundColor(.primary)

                        Text("已用时间")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 30)

            // 建议列表
            VStack(alignment: .leading, spacing: 12) {
                Text("建议")
                    .font(.headline)
                    .foregroundColor(.primary)

                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(suggestionList, id: \.self) { suggestion in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "lightbulb.fill")
                                    .font(.caption)
                                    .foregroundColor(.yellow)

                                Text(suggestion)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)

                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            .padding(.horizontal)

            Spacer()

            // 已拍照片预览
            if !coordinator.photos.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(coordinator.photos.indices, id: \.self) { index in
                            ZStack(alignment: .topTrailing) {
                                if let image = UIImage(data: coordinator.photos[index]) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 64, height: 64)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }

                                Button(action: {
                                    coordinator.removePhoto(at: index)
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white)
                                        .background(Circle().fill(Color.black.opacity(0.6)))
                                }
                                .offset(x: 4, y: -4)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(height: 72)
            }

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
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.8), Color.purple.opacity(0.6)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.horizontal)
            .padding(.bottom, 12)

            // 底部控制按钮
            HStack(spacing: 20) {
                // 暂停/继续按钮
                Button(action: coordinator.toggleTimer) {
                    HStack {
                        Image(systemName: coordinator.isTimerRunning ? "pause.fill" : "play.fill")
                        Text(coordinator.isTimerRunning ? "暂停" : "继续")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .cornerRadius(12)
                }

                // 完成按钮
                Button(action: {
                    showCompleteAlert = true
                }) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("完成")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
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
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("返回") {
                    if coordinator.isTimerRunning {
                        showCancelAlert = true
                    } else {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showPhotoCapture) {
            PhotoCaptureSheet { photoData in
                coordinator.addPhoto(photoData)
            }
        }
        .onAppear {
            // 自动开始计时
            coordinator.startTimer()
        }
        .onDisappear {
            // 如果计时器在运行，暂停
            if coordinator.isTimerRunning {
                coordinator.pauseTimer()
            }
        }
        .alert("完成任务", isPresented: $showCompleteAlert) {
            Button("继续任务", role: .cancel) { }
            Button("完成") {
                coordinator.completeTask()
                dismiss()
            }
        } message: {
            Text("确定要完成任务「\(coordinator.task.title)」吗？")
        }
        .alert("返回", isPresented: $showCancelAlert) {
            Button("继续任务", role: .cancel) {
                if !coordinator.isTimerRunning {
                    coordinator.startTimer()
                }
            }
            Button("放弃", role: .destructive) {
                coordinator.pauseTimer()
                dismiss()
            }
        } message: {
            Text("任务正在执行中，确定要返回吗？计时器将暂停。")
        }
    }

    // MARK: - Suggestion List (Dynamic based on task)

    private var suggestionList: [String] {
        let category = coordinator.task.categoryRaw ?? ""

        if category.contains("冥想") || coordinator.task.title.contains("冥想") {
            return [
                "找一个安静舒适的地方",
                "保持背部挺直，放松身体",
                "专注于呼吸，感受空气进出",
                "如果走神了，轻柔地把注意力拉回来",
                "建议冥想15-20分钟"
            ]
        } else if category.contains("运动") || coordinator.task.title.contains("运动") {
            return [
                "运动前先热身5-10分钟",
                "保持适当的水分摄入",
                "注意呼吸节奏",
                "如果感到不适，立即停止",
                "运动后记得拉伸"
            ]
        } else if category.contains("学习") || coordinator.task.title.contains("学习") {
            return [
                "找一个安静的学习环境",
                "关闭手机通知，保持专注",
                "使用番茄工作法（25分钟专注+5分钟休息）",
                "做好笔记，加深理解",
                "定期回顾所学内容"
            ]
        } else {
            return [
                "保持专注，全力以赴",
                "适时休息，避免疲劳",
                "记录重要信息和心得",
                "享受过程，收获成长",
                "完成后记得总结"
            ]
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
    task.duration = 30 * 60 // 30 minutes
    container.mainContext.insert(task)

    return TaskExecutionView(task: task)
        .modelContainer(container)
}
