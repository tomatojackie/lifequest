// MARK: - StatsOverviewSection.swift
import SwiftUI

struct StatsOverviewSection: View {
    let userProgress: UserProgress
    
    // Grid 布局定义
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("冒险概览")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            
            LazyVGrid(columns: columns, spacing: 16) {
                // 1. 等级
                StatCard(
                    title: "当前等级",
                    value: "Lv.\(userProgress.currentLevel)",
                    icon: "chart.bar.fill",
                    color: .blue
                )
                
                // 2. 总 XP
                StatCard(
                    title: "总 XP",
                    value: "\(userProgress.totalXP)",
                    icon: "sparkles",
                    color: .purple
                )
                
                // 3. 完成任务数
                // 假设 activeTasks 包含所有任务，筛选 completed
                let completedCount = userProgress.activeTasks.filter { $0.isCompleted }.count
                StatCard(
                    title: "完成任务",
                    value: "\(completedCount)",
                    icon: "checkmark.circle.fill",
                    color: .green
                )
                
                // 4. 已解锁称号
                StatCard(
                    title: "已解锁称号",
                    value: "\(userProgress.unlockedTitles.count)",
                    icon: "trophy.fill",
                    color: .orange
                )
            }
            .padding(.horizontal)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(color)
                    .padding(8)
                    .background(color.opacity(0.1))
                    .clipShape(Circle())
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    LinearGradient(
                        colors: [color.opacity(0.3), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}
