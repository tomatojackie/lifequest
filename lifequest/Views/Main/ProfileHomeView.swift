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
    
    // Navigation States
    @State private var showEditProfile = false
    @State private var showStatusEdit = false
    @State private var showTagSelection = false
    @State private var showStatsDetail = false
    @State private var showHighlightDetail = false
    @State private var showDailyReport = false
    @State private var showWeeklyReport = false
    
    // MARK: - Body
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 32) {
                if let progress = userProgress {
                    // 1. Identity Header
                    ProfileIdentityHeaderView(
                        progress: progress,
                        onEditProfile: { showEditProfile = true },
                        onEditTags: { showTagSelection = true } // Mock action
                    )
                    .padding(.top, 60)
                    
                    // 2. Status Line (Weakened)
                    StatusLineView(
                        progress: progress,
                        onTap: { showStatusEdit = true }
                    )
                    
                    // 3. Statistics Area
                    StatisticsView(
                        progress: progress,
                        onTap: { showStatsDetail = true }
                    )
                    .padding(.top, 8)
                    
                    // 4. Highlight Moments
                    HighlightMomentsView(
                        progress: progress,
                        onTap: { showHighlightDetail = true }
                    )
                    .padding(.top, 16)
                    
                    // 5. Report Generator
                    ReportGeneratorView(
                        onGenerateDaily: { showDailyReport = true },
                        onGenerateWeekly: { showWeeklyReport = true }
                    )
                        .padding(.bottom, 120)
                    
                } else {
                    ContentUnavailableView("Loading Profile...", systemImage: "person.circle")
                        .padding(.top, 100)
                }
            }
            .padding(.horizontal, 24)
        }
        .background(Color(uiColor: .systemBackground))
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
        // Placeholders for other sheets
        .sheet(isPresented: $showTagSelection) {
            Text("Tag Selection Placeholder")
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showStatsDetail) {
            if let progress = userProgress {
                StatisticsDetailView(progress: progress)
            }
        }
        .sheet(isPresented: $showDailyReport) {
            if let progress = userProgress {
                ReportResultView(reportType: .daily, userProgress: progress)
            }
        }
        .sheet(isPresented: $showWeeklyReport) {
            if let progress = userProgress {
                ReportResultView(reportType: .weekly, userProgress: progress)
            }
        }
    }
}

// MARK: - 1. Identity Header View

private struct ProfileIdentityHeaderView: View {
    @Bindable var progress: UserProgress
    let onEditProfile: () -> Void
    let onEditTags: () -> Void
    
    var body: some View {
        Button(action: onEditProfile) {
            HStack(alignment: .center, spacing: 16) {
                // Left: Avatar (88pt)
                if let avatarData = progress.avatarData,
                   let uiImage = UIImage(data: avatarData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 88, height: 88)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                } else {
                    Circle()
                        .fill(Color(uiColor: .secondarySystemBackground))
                        .frame(width: 88, height: 88)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(Color.gray.opacity(0.5))
                        )
                        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                }
                
                // Middle: Info VStack
                VStack(alignment: .leading, spacing: 6) {
                    // Row 1: Username
                    Text(progress.username)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                    
                    // Row 2: User Title
                    Text(validUserStyle(progress.userStyle))
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(Color.gray.opacity(0.6))
                    
                    // Row 3: Tags
                    if !progress.preferences.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(progress.preferences, id: \.self) { pref in
                                    if let category = FocusCategory(rawValue: pref) {
                                        Text("\(category.emoji) \(category.rawValue)")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Color.primary.opacity(0.9))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(
                                                Capsule()
                                                    .fill(Color(uiColor: .secondarySystemBackground))
                                            )
                                    }
                                }
                            }
                        }
                        .onTapGesture {
                            onEditTags()
                        }
                    }
                }
                .layoutPriority(1) // Ensure text takes available space
                
                Spacer()
                
                // Right: Chevron (Vertically Centered)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.gray.opacity(0.5))
            }
        }
        .buttonStyle(.plain)
    }
    
    // Helper to validate and format user style
    private func validUserStyle(_ style: String) -> String {
        // Only allow "铁血教练" and "避世诗人"
        // If current style is not one of them, map based on logic or default
        // For now, simple mapping or default to "避世诗人" if unknown, 
        // but user request implies these are the only two valid states.
        let validStyles = ["铁血教练", "避世诗人"]
        if validStyles.contains(style) {
            return style
        }
        // Fallback logic could be added here, for now return as is or default
        // Assuming the model might have other values, we might want to map "Urban Walker" etc.
        if style.contains("City") || style.contains("Walker") || style.contains("城市") {
             return "避世诗人" // Map urban walker to poet as requested (implied "not sharp enough")
        }
        return "避世诗人" // Default
    }
}

// MARK: - 2. Status Line View

private struct StatusLineView: View {
    @Bindable var progress: UserProgress
    let onTap: () -> Void
    
    var currentTimePeriod: TimePeriod {
        if let overrideRaw = progress.timePeriodOverrideRaw,
           let period = TimePeriod(rawValue: overrideRaw) {
            return period
        }
        return TimePeriod.current()
    }
    
    var currentCity: String {
        progress.currentCity ?? "Shanghai"
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 0) {
                StatusItem(icon: "location.fill", text: currentCity, color: .blue)
                Spacer()
                StatusItem(icon: "cloud.fill", text: "22°C", color: .cyan) // Mock
                Spacer()
                StatusItem(icon: currentTimePeriod.icon, text: currentTimePeriod.rawValue, color: .orange)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
    
    struct StatusItem: View {
        let icon: String
        let text: String
        let color: Color
        
        var body: some View {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(color)
                Text(text)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.8))
            }
        }
    }
}

// MARK: - 3. Statistics View

private struct StatisticsView: View {
    let progress: UserProgress
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 0) {
                StatItem(value: "\(progress.completedTasksCount)", label: "Completed")
                
                ThinDivider()
                
                StatItem(value: "\(progress.badges.count)", label: "Badges")
                
                ThinDivider()
                
                StatItem(value: "\(progress.currentLevel)", label: "Level")
            }
            .padding(.vertical, 16)
            .background(Color(uiColor: .secondarySystemBackground).opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
    
    struct StatItem: View {
        let value: String
        let label: String
        
        var body: some View {
            VStack(spacing: 4) {
                Text(value)
                    .font(.system(size: 26, weight: .medium, design: .rounded)) // 24-28pt
                    .foregroundStyle(Color.primary)
                
                Text(label)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Color.gray.opacity(0.6))
            }
            .frame(maxWidth: .infinity)
        }
    }
    
    struct ThinDivider: View {
        var body: some View {
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: 0.5) // Extremely thin
                .frame(height: 32)
        }
    }
}

// MARK: - 4. Highlight Moments View

private struct HighlightMomentsView: View {
    let progress: UserProgress
    let onTap: () -> Void
    
    struct TimelineItem: Identifiable {
        let id = UUID()
        let title: String
        let time: Date
        let description: String
    }
    
    var timelineItems: [TimelineItem] {
        var items: [TimelineItem] = []
        
        // Recent tasks (Top 3)
        let recentTasks = progress.activeTasks
            .filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? Date()) > ($1.completedAt ?? Date()) }
            .prefix(3)
        
        for task in recentTasks {
            items.append(TimelineItem(
                title: task.title,
                time: task.completedAt ?? Date(),
                description: task.taskDescription
            ))
        }
        
        // Recent badges (Top 2)
        let recentBadges = progress.badges
            .sorted { $0.unlockedAt > $1.unlockedAt }
            .prefix(2)
        
        for badge in recentBadges {
            items.append(TimelineItem(
                title: "获得徽章：\(badge.name)",
                time: badge.unlockedAt,
                description: badge.badgeDescription
            ))
        }
        
        return items.sorted { $0.time > $1.time }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button(action: onTap) {
                HStack {
                    Text("Highlights")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.primary)
                    Spacer()
                }
            }
            .buttonStyle(.plain)
            
            if timelineItems.isEmpty {
                Text("暂无高光时刻")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.gray.opacity(0.5))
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
    
    struct TimelineRow: View {
        let item: TimelineItem
        let isLast: Bool
        
        var body: some View {
            HStack(alignment: .top, spacing: 16) {
                // Timeline Graphics
                VStack(spacing: 0) {
                    // Dot
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.blue, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 10, height: 10)
                        .shadow(color: .blue.opacity(0.3), radius: 4, x: 0, y: 2)
                        .padding(.top, 20) // Align with card center vertically roughly or top
                    
                    // Line
                    if !isLast {
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [.blue.opacity(0.3), .purple.opacity(0.05)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 2)
                            .frame(maxHeight: .infinity)
                            .padding(.top, 4)
                            .padding(.bottom, -4) // Extend to next dot
                    }
                }
                .frame(width: 16)
                
                // Content Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        // Icon
                        Image(systemName: iconFor(item))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .padding(6)
                            .background(Color.primary.opacity(0.05))
                            .clipShape(Circle())
                        
                        Text(item.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.primary)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Text(formatDate(item.time))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    
                    Text(item.description)
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(16)
                .background(Color(uiColor: .secondarySystemBackground).opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
                )
                .padding(.bottom, 16)
            }
        }
        
        private func formatDate(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.dateFormat = "MM-dd"
            return formatter.string(from: date)
        }
        
        private func iconFor(_ item: TimelineItem) -> String {
            let title = item.title.lowercased()
            if title.contains("badge") || title.contains("徽章") { return "medal.fill" }
            if title.contains("run") || title.contains("运动") { return "figure.run" }
            if title.contains("read") || title.contains("读书") { return "book.fill" }
            if title.contains("coffee") || title.contains("咖啡") { return "cup.and.saucer.fill" }
            if title.contains("work") || title.contains("工作") { return "briefcase.fill" }
            return "star.fill"
        }
    }
}

// MARK: - 5. Report Generator View

private struct ReportGeneratorView: View {
    let onGenerateDaily: () -> Void
    let onGenerateWeekly: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            ReportCard(
                title: "生成今日报告",
                subtitle: "Today's Summary",
                icon: "doc.text",
                action: onGenerateDaily
            )
            
            ReportCard(
                title: "生成本周回顾",
                subtitle: "Weekly Review",
                icon: "chart.bar",
                action: onGenerateWeekly
            )
        }
    }
    
    struct ReportCard: View {
        let title: String
        let subtitle: String
        let icon: String
        let action: () -> Void
        
        var body: some View {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundStyle(Color.primary)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.primary)
                        
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(Color.gray.opacity(0.6))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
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
