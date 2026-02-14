// MARK: - ProfileHomeView.swift
import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Enums

enum TimePeriod: String, CaseIterable, Identifiable {
    case lateNight = "凌晨"
    case dawn = "黎明"
    case morning = "上午"
    case noon = "中午"
    case afternoon = "下午"
    case evening = "傍晚"
    case night = "夜晚"
    
    var id: String { rawValue }
    
    var timeRange: String {
        switch self {
        case .lateNight: return "00:00–05:00"
        case .dawn: return "05:00–08:00"
        case .morning: return "08:00–11:30"
        case .noon: return "11:30–13:30"
        case .afternoon: return "13:30–17:30"
        case .evening: return "17:30–20:00"
        case .night: return "20:00–24:00"
        }
    }
    
    var icon: String {
        switch self {
        case .lateNight: return "moon.zzz.fill"
        case .dawn: return "sunrise.fill"
        case .morning: return "sun.max.fill"
        case .noon: return "sun.max.circle.fill"
        case .afternoon: return "cloud.sun.fill"
        case .evening: return "sunset.fill"
        case .night: return "moon.stars.fill"
        }
    }
    
    static func current() -> TimePeriod {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<5: return .lateNight
        case 5..<8: return .dawn
        case 8..<11: return .morning
        case 11..<13: return .noon
        case 13..<17: return .afternoon
        case 17..<20: return .evening
        default: return .night
        }
    }
}

enum FocusCategory: String, CaseIterable, Identifiable {
    case sport = "运动"
    case party = "聚会"
    case bar = "酒吧"
    case exhibition = "看展"
    case coffee = "咖啡"
    case movie = "电影"
    case outdoor = "户外"
    case selfImprovement = "自我提升"
    
    var id: String { rawValue }
    
    var emoji: String {
        switch self {
        case .sport: return "🏃"
        case .party: return "🎉"
        case .bar: return "🍷"
        case .exhibition: return "🎨"
        case .coffee: return "☕"
        case .movie: return "🎬"
        case .outdoor: return "🌳"
        case .selfImprovement: return "🧘"
        }
    }
}

// MARK: - Main View

struct ProfileHomeView: View {
    @Query private var userProgressList: [UserProgress]
    private var userProgress: UserProgress? { userProgressList.first }
    
    @State private var showEditProfile = false
    @State private var showStatusEdit = false
    
    // MARK: - Body
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 32) {
                if let progress = userProgress {
                    // 1. Top Profile Info
                    ProfileHeaderView(progress: progress) {
                        showEditProfile = true
                    }
                    .padding(.top, 60)
                    
                    // 2. Current Status
                    CurrentStatusView(progress: progress) {
                        showStatusEdit = true
                    }
                    
                    // 3. Focus Areas
                    FocusAreasView(progress: progress)
                    
                    // 4. Highlight Moments
                    HighlightMomentsView(progress: progress)
                    
                    // 5. Report Generator
                    ReportGeneratorView()
                        .padding(.bottom, 40)
                    
                } else {
                    ContentUnavailableView("Loading Profile...", systemImage: "person.circle")
                        .padding(.top, 100)
                }
            }
            .padding(.horizontal, 24)
        }
        .background(AppTheme.Colors.background)
        .sheet(isPresented: $showEditProfile) {
            if let progress = userProgress {
                ProfileEditView(userProgress: progress)
            }
        }
        .sheet(isPresented: $showStatusEdit) {
            if let progress = userProgress {
                StatusEditView(progress: progress)
                    .presentationDetents([.fraction(0.4)])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}

// MARK: - 1. Profile Header View

private struct ProfileHeaderView: View {
    @Bindable var progress: UserProgress
    let onEdit: () -> Void
    
    var body: some View {
        Button(action: onEdit) {
            HStack(alignment: .center, spacing: 20) {
                // Avatar
                if let avatarData = progress.avatarData,
                   let uiImage = UIImage(data: avatarData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 88, height: 88)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                } else {
                    Circle()
                        .fill(AppTheme.Colors.surface)
                        .frame(width: 88, height: 88)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(AppTheme.Colors.textTertiary)
                        )
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    // Username
                    Text(progress.username + " 🌿") // Emoji appended as requested
                        .font(.system(size: 28, weight: .bold, design: .default))
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    
                    // User Style (Subtitle)
                    Text(progress.userStyle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .tracking(1.0)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textTertiary.opacity(0.5))
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 2. Current Status View

private struct CurrentStatusView: View {
    @Bindable var progress: UserProgress
    let onEdit: () -> Void
    
    var currentTimePeriod: TimePeriod {
        if let overrideRaw = progress.timePeriodOverrideRaw,
           let period = TimePeriod(rawValue: overrideRaw) {
            return period
        }
        return TimePeriod.current()
    }
    
    var currentCity: String {
        progress.currentCity ?? "San Francisco" // Default/System mock
    }
    
    var body: some View {
        Button(action: onEdit) {
            HStack(spacing: 0) {
                // City
                StatusItem(icon: "location.fill", text: currentCity)
                
                Divider()
                    .frame(height: 20)
                    .padding(.horizontal, 16)
                    .opacity(0.3)
                
                // Weather (Mock)
                StatusItem(icon: "cloud.sun.fill", text: "22°C")
                
                Divider()
                    .frame(height: 20)
                    .padding(.horizontal, 16)
                    .opacity(0.3)
                
                // Time
                StatusItem(icon: currentTimePeriod.icon, text: currentTimePeriod.rawValue)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppTheme.Colors.surface.opacity(0.5))
                    .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
    }
    
    private struct StatusItem: View {
        let icon: String
        let text: String
        
        var body: some View {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.Colors.accentPrimary)
                
                Text(text)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
    }
}

// MARK: - 3. Focus Areas View

private struct FocusAreasView: View {
    @Bindable var progress: UserProgress
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Focus Areas")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.textPrimary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(FocusCategory.allCases) { category in
                        let isSelected = progress.preferences.contains(category.rawValue)
                        
                        Button {
                            toggleCategory(category.rawValue)
                        } label: {
                            HStack(spacing: 6) {
                                Text(category.emoji)
                                Text(category.rawValue)
                            }
                            .font(.system(size: 13, weight: .medium))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(isSelected ? AppTheme.Colors.accentPrimary.opacity(0.15) : Color.clear)
                            )
                            .overlay(
                                Capsule()
                                    .stroke(isSelected ? Color.clear : AppTheme.Colors.textTertiary.opacity(0.3), lineWidth: 1)
                            )
                            .foregroundStyle(isSelected ? AppTheme.Colors.accentPrimary : AppTheme.Colors.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
    
    private func toggleCategory(_ category: String) {
        if let index = progress.preferences.firstIndex(of: category) {
            progress.preferences.remove(at: index)
        } else {
            progress.preferences.append(category)
        }
    }
}

// MARK: - 4. Highlight Moments View

private struct HighlightMomentsView: View {
    let progress: UserProgress
    
    // Merge tasks and badges into a single timeline model
    struct TimelineItem: Identifiable {
        let id = UUID()
        let title: String
        let time: Date
        let icon: String
        let description: String
        let type: ItemType
        
        enum ItemType {
            case task
            case badge
        }
    }
    
    var timelineItems: [TimelineItem] {
        var items: [TimelineItem] = []
        
        // Recent tasks
        let recentTasks = progress.activeTasks
            .filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? Date()) > ($1.completedAt ?? Date()) }
            .prefix(3)
        
        for task in recentTasks {
            items.append(TimelineItem(
                title: task.title,
                time: task.completedAt ?? Date(),
                icon: "checkmark.circle.fill",
                description: task.taskDescription,
                type: .task
            ))
        }
        
        // Recent badges
        let recentBadges = progress.badges
            .sorted { $0.unlockedAt > $1.unlockedAt }
            .prefix(2)
        
        for badge in recentBadges {
            items.append(TimelineItem(
                title: "获得徽章：\(badge.name)",
                time: badge.unlockedAt,
                icon: badge.iconName,
                description: badge.badgeDescription,
                type: .badge
            ))
        }
        
        // Sort by time descending
        return items.sorted { $0.time > $1.time }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Highlights")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.textPrimary)
            
            if timelineItems.isEmpty {
                Text("暂无高光时刻，快去完成一些任务吧！")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
                    .padding(.vertical, 20)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(timelineItems.enumerated()), id: \.element.id) { index, item in
                        TimelineRow(item: item, isLast: index == timelineItems.count - 1)
                    }
                }
            }
        }
    }
    
    private struct TimelineRow: View {
        let item: TimelineItem
        let isLast: Bool
        
        var body: some View {
            HStack(alignment: .top, spacing: 16) {
                // Time Line
                VStack(spacing: 0) {
                    Circle()
                        .fill(AppTheme.Colors.accentPrimary)
                        .frame(width: 8, height: 8)
                        .background(
                            Circle()
                                .fill(AppTheme.Colors.accentPrimary.opacity(0.2))
                                .frame(width: 16, height: 16)
                        )
                    
                    if !isLast {
                        Rectangle()
                            .fill(AppTheme.Colors.textTertiary.opacity(0.2))
                            .frame(width: 1)
                            .frame(minHeight: 60)
                    }
                }
                .padding(.top, 6)
                
                // Content
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(item.title)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        
                        Spacer()
                        
                        Text(formatDate(item.time))
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }
                    
                    Text(item.description)
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.bottom, isLast ? 0 : 24)
            }
        }
        
        private func formatDate(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.dateFormat = "MM-dd HH:mm"
            return formatter.string(from: date)
        }
    }
}

// MARK: - 5. Report Generator View

private struct ReportGeneratorView: View {
    var body: some View {
        HStack(spacing: 16) {
            ReportButton(
                title: "生成今日报告",
                subtitle: "任务 • 心情 • 摘要",
                icon: "doc.text.fill",
                color: Color.blue.opacity(0.1),
                accent: Color.blue
            )
            
            ReportButton(
                title: "生成本周回顾",
                subtitle: "高光 • 统计 • 关键词",
                icon: "chart.bar.fill",
                color: Color.purple.opacity(0.1),
                accent: Color.purple
            )
        }
    }
    
    private struct ReportButton: View {
        let title: String
        let subtitle: String
        let icon: String
        let color: Color
        let accent: Color
        
        var body: some View {
            Button {
                // Action placeholder
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 24))
                        .foregroundStyle(accent)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(color)
                )
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Status Edit View (Bottom Sheet)

struct StatusEditView: View {
    @Bindable var progress: UserProgress
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Current Location")) {
                    TextField("City", text: Binding(
                        get: { progress.currentCity ?? "" },
                        set: { progress.currentCity = $0 }
                    ))
                }
                
                Section(header: Text("Time Period")) {
                    Picker("Select Period", selection: $progress.timePeriodOverrideRaw) {
                        Text("Auto").tag(String?.none)
                        ForEach(TimePeriod.allCases) { period in
                            Text(period.rawValue).tag(String?.some(period.rawValue))
                        }
                    }
                }
            }
            .navigationTitle("Update Status")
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
