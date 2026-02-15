import SwiftUI
import SwiftData

struct StatisticsDetailView: View {
    let progress: UserProgress
    @Environment(\.dismiss) private var dismiss
    
    var completedTasks: [ActiveTask] {
        progress.activeTasks
            .filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? Date()) > ($1.completedAt ?? Date()) }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 1. Level & XP Card
                    LevelProgressCard(progress: progress)
                    
                    // 2. Badges Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Badges (\(progress.badges.count))")
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                            .padding(.horizontal)
                        
                        if progress.badges.isEmpty {
                            ContentUnavailableView("No Badges Yet", systemImage: "medal")
                                .frame(height: 150)
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 16) {
                                ForEach(progress.badges) { badge in
                                    BadgeItemView(badge: badge)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // 3. Completed Tasks Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Completed Tasks (\(completedTasks.count))")
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                            .padding(.horizontal)
                        
                        if completedTasks.isEmpty {
                            ContentUnavailableView("No Completed Tasks", systemImage: "checklist")
                                .frame(height: 150)
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(completedTasks) { task in
                                    CompletedTaskRow(task: task)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Achievements")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Subviews

struct LevelProgressCard: View {
    let progress: UserProgress
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Level \(progress.currentLevel)")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Total XP: \(progress.totalXP)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                
                Image(systemName: "crown.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.yellow)
                    .shadow(color: .orange.opacity(0.3), radius: 4)
            }
            
            // Progress Bar (Mockup for next level)
            // Assuming 100 XP per level for simple visualization if engine logic isn't available
            // Or just show a generic progress bar
            VStack(alignment: .leading, spacing: 6) {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 8)
                        
                        // Mock progress: just random or based on modulo 100
                        let progressValue = Double(progress.totalXP % 100) / 100.0
                        Capsule()
                            .fill(Color.blue)
                            .frame(width: geometry.size.width * max(0.05, progressValue), height: 8)
                    }
                }
                .frame(height: 8)
                
                HStack {
                    Text("XP Progress")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(progress.totalXP % 100) / 100 XP")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }
}

struct BadgeItemView: View {
    let badge: AchievementBadge
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.1))
                    .frame(width: 60, height: 60)
                
                Image(systemName: badge.iconName)
                    .font(.system(size: 28))
                    .foregroundStyle(.blue)
            }
            
            Text(badge.name)
                .font(.caption)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(12)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct CompletedTaskRow: View {
    let task: ActiveTask
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.title3)
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
                
                if let completedAt = task.completedAt {
                    Text(completedAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                if let loc = task.completedLocation {
                    Text(loc)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            Spacer()
            
            Text("+\(task.xpReward) XP")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(.orange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.1))
                .clipShape(Capsule())
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
