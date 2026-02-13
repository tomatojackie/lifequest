// MARK: - LegacyProfileView.swift
import SwiftUI
import SwiftData

struct LegacyProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var userProgresses: [UserProgress]
    
    // 获取第一个用户进度
    var userProgress: UserProgress? {
        userProgresses.first
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                if let progress = userProgress {
                    VStack(spacing: 24) {
                        // 1. 顶部身份卡片
                        IdentityHeaderView(userProgress: progress)
                        
                        // 2. 数据概览
                        StatsOverviewSection(userProgress: progress)
                        
                        // 3. 称号履历
                        TitleHistoryTimeline(
                            historyRecords: progress.titleHistory,
                            activeTitleID: progress.activeTitle?.id
                        )
                        
                        // 4. 里程碑
                        MilestoneTimeline(milestones: progress.milestones)
                        
                        // 5. 塔罗时刻
                        TarotMomentSection(milestones: progress.milestones)
                    }
                    .padding(.vertical)
                } else {
                    ContentUnavailableView("档案未建立", systemImage: "person.crop.circle.badge.questionmark")
                        .onAppear {
                            // 自动初始化 (如果不存在)
                            if userProgresses.isEmpty {
                                let newProgress = UserProgress()
                                modelContext.insert(newProgress)
                            }
                        }
                }
            }
            .background(
                LinearGradient(
                    colors: [Color(uiColor: .systemGroupedBackground), Color(uiColor: .systemBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .navigationTitle("冒险档案")
            .refreshable {
                // SwiftData 自动响应变化，通常不需要手动刷新逻辑
                // 这里可以放置网络同步等逻辑
            }
        }
    }
}

#Preview {
    LegacyProfileView()
        .modelContainer(for: [
            UserProgress.self,
            ActiveTask.self,
            AchievementBadge.self,
            XPTransaction.self,
            PlayerTitle.self,
            TitleHistoryRecord.self,
            MilestoneRecord.self
        ], inMemory: true)
}
