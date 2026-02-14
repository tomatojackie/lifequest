// MARK: - LifeStoryView.swift
import SwiftUI
import SwiftData

struct LifeStoryView: View {
    @Environment(\.modelContext) private var modelContext
    
    // 数据源
    @Query private var userProgresses: [UserProgress]
    @Query(sort: \TitleHistoryRecord.unlockedAt, order: .reverse) private var titleHistory: [TitleHistoryRecord]
    @Query(sort: \MilestoneRecord.timestamp, order: .reverse) private var milestones: [MilestoneRecord]
    
    // 状态
    @State private var generatedStory: String = ""
    @State private var lastGeneratedDate: Date?
    @State private var isGenerating: Bool = false
    @State private var errorMessage: String?
    @State private var opacity: Double = 0.0
    
    // 依赖
    private let generator = LifeStoryGenerator()
    @State private var cache: LifeStoryCache? // 在 onAppear 初始化
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 1. 标题头
                VStack(spacing: 8) {
                    Text("命运传记")
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    
                    HStack {
                        Image(systemName: "cpu")
                            .font(.caption)
                        Text("本地 AI 生成")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                }
                .padding(.top, 20)
                
                // 2. 故事卷轴内容
                ZStack {
                    // 背景卷轴效果
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(uiColor: .secondarySystemBackground))
                        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    
                    if isGenerating {
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("正在编织命运...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 200)
                    } else if let error = errorMessage {
                        VStack(spacing: 16) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.largeTitle)
                                .foregroundStyle(.orange)
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            
                            Button("重试") {
                                generateNewStory()
                            }
                        }
                        .padding()
                        .frame(minHeight: 200)
                    } else if generatedStory.isEmpty {
                        // 初始空状态 (如果缓存也为空)
                        VStack(spacing: 16) {
                            Image(systemName: "book.closed")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text("暂无传记")
                                .foregroundStyle(.secondary)
                            
                            Button("开始书写") {
                                generateNewStory()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .frame(minHeight: 200)
                    } else {
                        // 故事文本
                        VStack(alignment: .leading, spacing: 16) {
                            Text(generatedStory)
                                .font(.system(size: 18, design: .serif))
                                .lineSpacing(8)
                                .foregroundStyle(.primary)
                                .opacity(opacity) // 淡入动画
                            
                            if let date = lastGeneratedDate {
                                Text("记录于: \(date.formatted())")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                        }
                        .padding(24)
                    }
                }
                .padding(.horizontal)
                
                // 3. 操作区
                if !isGenerating && !generatedStory.isEmpty {
                    Button(action: generateNewStory) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("重新生成")
                        }
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple.opacity(0.1))
                        .foregroundStyle(.purple)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 40)
        }
        .background(
            LinearGradient(
                colors: [Color(uiColor: .systemBackground), Color(uiColor: .secondarySystemBackground)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .onAppear {
            initialize()
        }
        .onChange(of: generatedStory) { _, _ in
            withAnimation(.easeIn(duration: 1.0)) {
                opacity = 1.0
            }
        }
    }
    
    // MARK: - Logic
    
    private func initialize() {
        // 1. 初始化 Cache
        if cache == nil {
            cache = LifeStoryCache(modelContext: modelContext)
        }
        
        // 2. 加载缓存
        if let record = cache?.loadLatestStory() {
            self.generatedStory = record.content
            self.lastGeneratedDate = record.generatedAt
            self.opacity = 1.0
        }
    }
    
    private func generateNewStory() {
        guard let progress = userProgresses.first else {
            errorMessage = "未找到用户档案"
            return
        }
        
        // 1. 状态重置
        isGenerating = true
        errorMessage = nil
        opacity = 0.0 // 准备淡入
        
        Task {
            // 2. 构建 Prompt
            // 这是一个纯函数，不需要 MainActor，但在 Task 中运行安全
            let prompt = LifeStoryPromptBuilder.build(
                userProgress: progress,
                titleHistory: titleHistory,
                milestones: milestones
            )
            
            do {
                // 3. 生成 (模拟异步)
                let story = try await generator.generateStory(from: prompt)
                
                // 4. 更新 UI & 缓存 (MainActor)
                await MainActor.run {
                    self.generatedStory = story
                    self.lastGeneratedDate = Date()
                    self.isGenerating = false
                    
                    // 保存到缓存
                    cache?.saveStory(story)
                }
            } catch {
                await MainActor.run {
                    self.isGenerating = false
                    if let genError = error as? LifeStoryGenerator.GenerationError {
                        switch genError {
                        case .modelUnavailable:
                            self.errorMessage = "本地模型不可用"
                        case .permissionDenied:
                            self.errorMessage = "未获得生成权限"
                        case .inferenceFailed(let reason):
                            self.errorMessage = "生成失败: \(reason)"
                        case .outputTooLong:
                            self.errorMessage = "生成内容过长"
                        }
                    } else {
                        self.errorMessage = "未知错误: \(error.localizedDescription)"
                    }
                }
            }
        }
    }
}

#Preview {
    LifeStoryView()
        .modelContainer(for: [UserProgress.self, TitleHistoryRecord.self, MilestoneRecord.self, LifeStoryRecord.self, ActiveTask.self, AchievementBadge.self, XPTransaction.self, PlayerTitle.self], inMemory: true)
}
