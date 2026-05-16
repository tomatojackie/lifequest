import SwiftUI
import SwiftData
import Combine
import UIKit
import Speech
import PhotosUI

// MARK: - Scroll Offset Preference Key
struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Constants
private let kHeroHeight: CGFloat = 220 // Reduced by ~30% from 380 to be more of a "Header Panel"

// MARK: - Task Theme System
struct TaskTheme {
    var primaryColor: Color
    var secondaryColor: Color
    var gradient: LinearGradient
    var textColor: Color
    var isDarkTheme: Bool
    var accentColor: Color // Added for UI elements on white backgrounds
    
    static func forTask(_ type: TaskType) -> TaskTheme {
        switch type {
        case .music, .creative:
            let lightPurple = Color(hex: "F3E5F5") // Very light purple
            let darkPurple = Color(hex: "4A148C") // Deep purple
            return TaskTheme(
                primaryColor: lightPurple,
                secondaryColor: lightPurple,
                gradient: LinearGradient(colors: [lightPurple, lightPurple], startPoint: .top, endPoint: .bottom),
                textColor: darkPurple,
                isDarkTheme: false,
                accentColor: darkPurple
            )
        case .running:
            let lightMint = Color(hex: "E0F2F1")
            let darkTeal = Color(hex: "004D40")
            return TaskTheme(
                primaryColor: lightMint,
                secondaryColor: lightMint,
                gradient: LinearGradient(colors: [lightMint, lightMint], startPoint: .top, endPoint: .bottom),
                textColor: darkTeal,
                isDarkTheme: false,
                accentColor: darkTeal
            )
        case .reading, .general:
             let lightBlue = Color(hex: "E3F2FD") // Very light blue
             let darkBlue = Color(hex: "0D47A1") // Deep blue
             return TaskTheme(
                primaryColor: lightBlue,
                secondaryColor: lightBlue,
                gradient: LinearGradient(colors: [lightBlue, lightBlue], startPoint: .top, endPoint: .bottom),
                textColor: darkBlue,
                isDarkTheme: false,
                accentColor: darkBlue
            )
        }
    }
}

// MARK: - Polymorphic Button Status
enum TaskButtonStatus {
    case starting
    case paused
    case finishing
    case completed // Added
    
    var gradient: LinearGradient {
        switch self {
        case .starting:
            return LinearGradient(colors: [Color(hex: "00C6FF"), Color(hex: "9D50BB")], startPoint: .leading, endPoint: .trailing)
        case .paused:
            return LinearGradient(colors: [Color(hex: "FF8008"), Color(hex: "FFC837")], startPoint: .leading, endPoint: .trailing)
        case .finishing:
             // Stop/Finish (Active Timer) -> Maybe Green or Red?
             // If user says "Square means pause", they might want "Stop" to be a Square.
             // But they said "Close button icon shouldn't be square".
             // Close button is .completed.
             // So for .finishing (Stop), let's use Red.
            return LinearGradient(colors: [Color(hex: "FF416C"), Color(hex: "FF4B2B")], startPoint: .leading, endPoint: .trailing)
        case .completed:
             // Close -> Red or Neutral? Screenshot shows Red.
            return LinearGradient(colors: [Color(hex: "FF416C"), Color(hex: "FF4B2B")], startPoint: .leading, endPoint: .trailing)
        }
    }
    
    var icon: String {
        switch self {
        case .starting: return "play.fill"
        case .paused: return "pause.fill"
        case .finishing: return "flag.checkered" // Changed from stop.fill
        case .completed: return "checkmark" // Save/Complete
        }
    }
}

// MARK: - Main View
struct iOS26TaskDetailView: View {
    @Bindable var task: IntegratedTask
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    @Query private var userProgresses: [UserProgress]
    
    @State private var scrollOffset: CGFloat = 0
    
    // Timer State
    @State private var timeRemaining: TimeInterval = 45 * 60 // 45 minutes
    @State private var elapsedTime: TimeInterval = 0 // For Stopwatch mode
    @State private var isTimerActive: Bool = false
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    // Timer Mode Logic
    private var isTimeBound: Bool {
        // Updated: Music is now non-time-bound (Count Up)
        return task.type == .reading || task.type == .creative
    }
    
    // Theme & Status Logic
    private var theme: TaskTheme {
        TaskTheme.forTask(task.type)
    }
    
    private var buttonStatus: TaskButtonStatus {
        if task.phase == .preparation {
            return .starting
        } else if task.phase == .execution {
            return isTimerActive ? .finishing : .paused
        } else if task.phase == .completed {
            return .completed
        } else {
            return .completed // Default
        }
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                // 1. Stretchy Hero Section
                GeometryReader { proxy in
                    let minY = proxy.frame(in: .global).minY
                    
                    HeroSection(task: task, scrollOffset: minY, theme: theme)
                }
                .frame(height: kHeroHeight) // Base Height Placeholder
                
                // 2. Content
                VStack(spacing: 24) {
                    TaskContentGrid(
                        task: task,
                        timeRemaining: timeRemaining,
                        elapsedTime: elapsedTime,
                        isTimerActive: isTimerActive,
                        isTimeBound: isTimeBound,
                        theme: theme
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 40) // Bottom padding for content
                .frame(maxWidth: .infinity)
                .background(Color.white) // Ensure content covers the fixed background
            }
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(key: ScrollOffsetKey.self, value: proxy.frame(in: .global).minY)
                }
            )
        }
        .ignoresSafeArea(edges: .top)
        .background(
            GeometryReader { proxy in
                VStack(spacing: 0) {
                    theme.primaryColor
                        .frame(height: proxy.size.height / 2) // Cover pull-down area
                        .ignoresSafeArea()
                    Color.white
                        .ignoresSafeArea()
                }
            }
        )
        .safeAreaInset(edge: .bottom) {
            // 3. Integrated Bottom Dock (Seamless)
            VStack(spacing: 0) {
                HStack(spacing: 20) {
                    // Secondary Action: Finish (Only when paused in Execution for non-time-bound)
                    if task.phase == .execution && !isTimeBound && !isTimerActive {
                        Button(action: {
                            withAnimation {
                                task.phase = .recording
                                isTimerActive = false
                            }
                        }) {
                            Image(systemName: "flag.checkered")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(
                                    Circle()
                                        .fill(Color.blue)
                                        .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
                                )
                        }
                        .transition(.scale.combined(with: .opacity).animation(.spring))
                    }
                    
                    // Primary Action Button (Polymorphic)
                    Button(action: handleFabAction) {
                        HStack(spacing: 8) {
                            Image(systemName: buttonStatus.icon)
                                .font(.headline)
                                .fontWeight(.bold)
                            
                            Text(getFabTitle())
                                .font(.headline)
                                .fontWeight(.bold)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            buttonStatus.gradient
                        )
                        .clipShape(Capsule())
                        .shadow(color: theme.accentColor.opacity(0.3), radius: 15, x: 0, y: 10)
                        .overlay(
                            Capsule()
                                .stroke(LinearGradient(colors: [.white.opacity(0.3), .clear], startPoint: .top, endPoint: .bottom), lineWidth: 1)
                        )
                    }
                    .animation(.spring(), value: buttonStatus) // Smooth transition
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 8) // Small padding above home indicator
            }
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(theme.accentColor.opacity(0.05)) // Theme Tint
                    .ignoresSafeArea(edges: .bottom)
            )
            .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: -5)
        }
        .onPreferenceChange(ScrollOffsetKey.self) { value in
            self.scrollOffset = value
            
            // Pull to Dismiss Logic
            if value > 120 {
                dismiss()
            }
        }
        .overlay(alignment: .top) {
            // 4. Custom Navigation Bar (Collapsible)
            CustomNavigationBar(
                title: task.title,
                scrollOffset: scrollOffset,
                theme: theme,
                onDismiss: { dismiss() }
            )
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear {
            initializeTimer()
        }
        .onReceive(timer) { _ in
            handleTimerTick()
        }
    }

    
    // MARK: - Logic Helpers
    private func initializeTimer() {
        if task.phase == .execution {
            if let startedAt = task.startedAt {
                // Running
                let elapsed = Date().timeIntervalSince(startedAt) + task.accumulatedTime
                if isTimeBound {
                    timeRemaining = max(0, task.duration - elapsed)
                    if timeRemaining <= 0 {
                        timeRemaining = 0
                        isTimerActive = false
                    } else {
                        isTimerActive = true
                    }
                } else {
                    elapsedTime = elapsed
                    isTimerActive = true
                }
            } else {
                // Paused (Execution phase but no start time)
                if isTimeBound {
                     // Time bound usually doesn't support pause in this simple logic unless we add accumulatedTime support there too.
                     // But user asked for non-time-bound.
                     // Assuming time-bound logic remains as is (no pause requested yet, or handled differently).
                     // But for consistency, let's just handle non-time-bound pause here.
                     isTimerActive = false
                } else {
                    elapsedTime = task.accumulatedTime
                    isTimerActive = false
                }
            }
        } else if task.phase == .preparation {
            if isTimeBound {
                timeRemaining = task.duration
            } else {
                elapsedTime = 0
            }
        }
    }
    
    private func handleTimerTick() {
        if isTimerActive {
            if let startedAt = task.startedAt {
                let currentElapsed = Date().timeIntervalSince(startedAt)
                let totalElapsed = currentElapsed + task.accumulatedTime
                
                if isTimeBound {
                    // Note: Time bound logic assumes continuous run in original code.
                    // If we want to support pause for time-bound, we need to subtract accumulatedTime from duration?
                    // Actually: timeRemaining = duration - totalElapsed
                    timeRemaining = max(0, task.duration - totalElapsed)
                    if timeRemaining <= 0 {
                        timeRemaining = 0
                        isTimerActive = false
                    }
                } else {
                    elapsedTime = totalElapsed
                }
            }
        }
    }
    
    private func handleFabAction() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            switch task.phase {
            case .preparation:
                task.phase = .execution
                task.startedAt = Date()
                if task.firstStartedAt == nil {
                    task.firstStartedAt = Date()
                }
                if isTimeBound {
                    task.duration = max(task.duration, 60)
                }
                isTimerActive = true
                updateActiveTaskStart()
            case .execution:
                if isTimeBound {
                    if timeRemaining <= 0 {
                        task.phase = .recording
                        // Auto-save completion time if not already set
                        if task.completedAt == nil {
                            task.completedAt = Date()
                        }
                    } else {
                        // Pause/Resume for Time-Bound Tasks
                        if isTimerActive {
                            // Pause
                            if let startedAt = task.startedAt {
                                task.accumulatedTime += Date().timeIntervalSince(startedAt)
                            }
                            task.startedAt = nil
                            isTimerActive = false
                            
                            // Ensure firstStartedAt is preserved/patched
                            if task.firstStartedAt == nil {
                                task.firstStartedAt = Date().addingTimeInterval(-task.accumulatedTime)
                            }
                            
                            updateActiveTaskStart()
                        } else {
                            // Resume
                            task.startedAt = Date()
                            isTimerActive = true
                            
                            // Ensure firstStartedAt is preserved/patched
                            if task.firstStartedAt == nil {
                                task.firstStartedAt = Date()
                            }
                            
                            updateActiveTaskStart()
                        }
                    }
                } else {
                    // Non-time-bound: Toggle Pause/Resume
                    if isTimerActive {
                        // Pause
                        if let startedAt = task.startedAt {
                            task.accumulatedTime += Date().timeIntervalSince(startedAt)
                        }
                        task.startedAt = nil
                        isTimerActive = false
                        
                        // Ensure firstStartedAt is preserved/patched
                        if task.firstStartedAt == nil {
                             task.firstStartedAt = Date().addingTimeInterval(-task.accumulatedTime)
                        }
                        
                        updateActiveTaskStart() // Save state
                    } else {
                        // Resume
                        task.startedAt = Date()
                        isTimerActive = true
                        
                        // Ensure firstStartedAt is preserved/patched
                        if task.firstStartedAt == nil {
                            task.firstStartedAt = Date()
                        }
                        
                        updateActiveTaskStart() // Save state
                    }
                }
            case .recording:
                task.phase = .completed
                completeActiveTask()
            case .completed:
                dismiss()
            }
        }
    }
    
    private func updateActiveTaskStart() {
        guard let sourceID = task.sourceTaskID else { return }
        let descriptor = FetchDescriptor<ActiveTask>(predicate: #Predicate { $0.id == sourceID })
        if let activeTask = try? modelContext.fetch(descriptor).first {
            activeTask.startedAt = task.startedAt
            activeTask.firstStartedAt = task.firstStartedAt
            activeTask.completedAt = task.completedAt
            activeTask.duration = task.duration
            activeTask.accumulatedTime = task.accumulatedTime
            try? modelContext.save()
        }
    }
    
    private func completeActiveTask() {
        guard let sourceID = task.sourceTaskID else { return }
        let descriptor = FetchDescriptor<ActiveTask>(predicate: #Predicate { $0.id == sourceID })
        guard let activeTask = try? modelContext.fetch(descriptor).first else { return }
        guard !activeTask.isCompleted else { return }
        
        activeTask.isCompleted = true
        let now = Date()
        activeTask.completedAt = now
        
        // Save recording data
        activeTask.recordingText = task.recordingText.isEmpty ? nil : task.recordingText
        activeTask.recordingAudioData = task.recordingAudioData
        
        // Update view model
        task.completedAt = now
        
        let context = ContextMonitor.shared.currentContext
        activeTask.completedLocation = context.city
        activeTask.completedWeather = context.weatherCondition.rawValue
        
        if let userProgress = userProgresses.first {
            let engine = AchievementEngine(userProgress: userProgress)
            engine.grantXP(amount: activeTask.xpReward, source: "完成任务: \(activeTask.title)")
        }
        
        try? modelContext.save()
    }
    
    // MARK: - Fab Helper
    private func getFabTitle() -> String {
        switch task.phase {
        case .preparation:
            return "Start Quest"
        case .execution:
            if isTimeBound {
                if timeRemaining <= 0 {
                    return "Complete"
                } else {
                    return isTimerActive ? "Pause" : "Resume"
                }
            } else {
                return isTimerActive ? "Pause" : "Resume"
            }
        case .recording:
            return "Save Insight"
        case .completed:
            return "Close"
        }
    }
}

// MARK: - Hero Section
struct HeroSection: View {
    var task: IntegratedTask
    var scrollOffset: CGFloat
    var theme: TaskTheme
    
    // Unified Transform State
    private var isPullingDown: Bool {
        scrollOffset > 0
    }
    
    private var isDismissing: Bool {
        scrollOffset > 100
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // 1. Background Layer (Unified with content)
            ZStack {
                // Base Gradient - Dynamic Theme
                theme.gradient
                    .overlay(
                        LinearGradient(
                            colors: [.white.opacity(0.1), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                
                // Aurora Blobs
                GeometryReader { proxy in
                    ZStack {
                        Circle()
                            .fill(theme.secondaryColor.opacity(0.15))
                            .blur(radius: 60)
                            .offset(x: -proxy.size.width * 0.2, y: -proxy.size.height * 0.2)
                        
                        Circle()
                            .fill(theme.primaryColor.opacity(0.1))
                            .blur(radius: 50)
                            .offset(x: proxy.size.width * 0.3, y: proxy.size.height * 0.1)
                    }
                }
                
                // Subtle Noise
                Rectangle()
                    .fill(Color.black.opacity(0.02))
                    .blendMode(.overlay)
            }
            // Clip shape for rounded bottom corners
            .clipShape(
                .rect(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 40,
                    bottomTrailingRadius: 40,
                    topTrailingRadius: 0
                )
            )
            .ignoresSafeArea(edges: .top) // Requirement 4: Eliminate white bar
            
            // 2. Content Layer (Unified Transform)
            VStack(spacing: 0) {
                // Top Spacer to clear Status Bar + Back Button area
                // Dynamic Island ~54pt + Padding ~10pt + Back Button ~40pt
                // We want the title to be positioned rhythmically below the back button.
                Color.clear.frame(height: 80)
                
                VStack(spacing: 4) {
                    // Title
                Text(task.title)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(theme.textColor.opacity(0.95))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 24)
                    .padding(.top, 0) // Removed extra top padding
                    .padding(.leading, 40) // Navigation Polish: Displace title to avoid back button
                
                // Summary
                Text(task.summary)
                    .font(.system(size: 16, weight: .medium, design: .default))
                    .foregroundColor(theme.textColor.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 32)
                
                // Tags
                HStack(spacing: 12) {
                    TagView(icon: "tag.fill", text: task.type.rawValue, isDark: theme.isDarkTheme)
                    TagView(icon: "sparkles", text: "\(task.xpReward) XP", isDark: theme.isDarkTheme)
                    TagView(icon: "trophy.fill", text: task.rarity.rawValue, isDark: theme.isDarkTheme)
                }
                    .padding(.top, 8)
                    .padding(.bottom, 24) // Slim the Green Block: Reduced from default/implicit
                }
                
                Spacer() // Push content up
                
                // Scroll Up Logic (Parallax/Fade) - Only when scrolling UP (offset < 0)
                .opacity(scrollOffset < 0 ? calculateOpacity() : 1)
                .scaleEffect(scrollOffset < 0 ? calculateScale() : 1)
                .blur(radius: scrollOffset < 0 ? calculateBlur() : 0)
                .offset(y: scrollOffset < 0 ? calculateOffset() : 0)
            }
        }
        // Unified Transform: Apply to whole container
        // Key Fix: Move text and background together when pulling down
        .frame(height: kHeroHeight) // Fixed height, let parent background fill gap
        .offset(y: min(0, scrollOffset)) // Only apply parallax offset when scrolling up. When pulling down (offset > 0), offset is 0.
        // Pull-to-dismiss logic (whole view moves down if offset > 100 handled by parent/offset)
        // Actually, if we want pull-to-dismiss visual feedback, we might want to offset positively?
        // But user said "min(0, scrollOffset)". This disables positive offset.
        // Wait, if offset is 0, view stays in place relative to scroll content.
        // Since scroll content moves down, view moves down.
        // So visual feedback exists!
    }
    
    // Helper functions for scroll-driven animations
    private func calculateOpacity() -> Double {
        // Fade out as we scroll up (offset becomes negative)
        // Start fading at -50, fully transparent at -150
        if scrollOffset < -50 {
            let progress = min(1, abs(scrollOffset + 50) / 100)
            return 1 - progress
        }
        return 1
    }
    
    private func calculateScale() -> CGFloat {
        // Scale down slightly as we scroll up
        if scrollOffset < 0 {
            let progress = min(1, abs(scrollOffset) / 200)
            return 1 - (progress * 0.2)
        }
        return 1
    }
    
    private func calculateBlur() -> CGFloat {
        // Blur as we scroll up
        if scrollOffset < -50 {
            let progress = min(1, abs(scrollOffset + 50) / 100)
            return progress * 10
        }
        return 0
    }
    
    private func calculateOffset() -> CGFloat {
        // Parallax effect: move content up slower than background
        if scrollOffset < 0 {
            return -scrollOffset * 0.3
        }
        return 0
    }
}

// MARK: - Custom Navigation Bar
struct CustomNavigationBar: View {
    var title: String
    var scrollOffset: CGFloat
    var theme: TaskTheme?
    var onDismiss: () -> Void
    
    private var showSmallTitle: Bool {
        return scrollOffset < -140
    }
    
    var body: some View {
        ZStack {
            // Background (visible only when scrolled up)
            if showSmallTitle {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .ignoresSafeArea(edges: .top)
                    .frame(height: 0) // Height controlled by safe area inset automatically if placed right, but here we are overlay.
                    // Actually, we need a fixed height or match safe area.
                    // Standard nav bar height is ~44 + safe area top.
                    .frame(maxWidth: .infinity)
                    .frame(height: 100) // Approx height including dynamic island area
                    .overlay(alignment: .bottom) {
                        Divider()
                    }
                    .transition(.opacity)
            }
            
            HStack {
                Button(action: onDismiss) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 16, weight: .bold)) // Refined font weight
                        .foregroundColor(showSmallTitle ? .primary : (theme?.textColor ?? .white))
                        .frame(width: 32, height: 32) // Navigation Polish: 32x32
                        .background(
                            showSmallTitle ? AnyShapeStyle(Color.clear) : AnyShapeStyle(Color.secondary.opacity(0.1)),
                            in: Circle()
                        )
                        .background(
                            showSmallTitle ? AnyShapeStyle(Color.clear) : AnyShapeStyle(.ultraThinMaterial),
                            in: Circle()
                        )
                }
                .padding(.leading, 16)
                
                Spacer()
            }
            .padding(.top, 50) // Adjust for status bar/Dynamic Island
            .padding(.bottom, 10)
            
            // Center Title (Collapsible)
            if showSmallTitle {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .padding(.top, 50)
            }
        }
        .frame(height: 100, alignment: .top)
        .animation(.easeInOut(duration: 0.2), value: showSmallTitle)
    }
}


// MARK: - Tag View
struct TagView: View {
    var icon: String
    var text: String
    var isDark: Bool = false
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption2)
            Text(text)
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .background(isDark ? .ultraThinMaterial : .thinMaterial)
        .clipShape(Capsule())
        .foregroundColor(isDark ? .white.opacity(0.9) : .primary.opacity(0.7))
    }
}

// MARK: - Task Content Grid
struct TaskContentGrid: View {
    @Bindable var task: IntegratedTask
    var timeRemaining: TimeInterval
    var elapsedTime: TimeInterval
    var isTimerActive: Bool
    var isTimeBound: Bool
    var theme: TaskTheme? = nil
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        VStack(spacing: 16) {
            // 1. Timer & Info Card (Grid Layout)
            LazyVGrid(columns: columns, spacing: 16) {
                TimerCard(
                    timeRemaining: timeRemaining,
                    elapsedTime: elapsedTime,
                    isActive: isTimerActive,
                    phase: task.phase,
                    isTimeBound: isTimeBound,
                    totalDuration: task.duration,
                    theme: theme
                )
                
                TaskInfoCard(task: task)
            }
            
            // 2. Suggestions (Full Width Row - Isolated from Grid)
            SuggestionsCard(task: task, theme: theme)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 2.5 Photo Capture for Execution Phase (Full Width Row)
            if task.phase == .execution {
                ExecutionPhotoCaptureView(task: task)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // 3. Recording (Full Width Row)
            if task.phase == .recording || task.phase == .completed {
                RecordingView(task: task)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Timer Card (Refactored)
struct TimerCard: View {
    var timeRemaining: TimeInterval
    var elapsedTime: TimeInterval = 0
    var isActive: Bool
    var phase: TaskPhase
    var isTimeBound: Bool = true
    var totalDuration: TimeInterval? // Added totalDuration
    var theme: TaskTheme? = nil // Optional theme

    private var durationString: String {
        guard let duration = totalDuration else { return "45m" }
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 {
            return minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
        }
        return "\(minutes)m"
    }
    
    private var timeString: String {
        let time = isTimeBound ? timeRemaining : elapsedTime
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    var body: some View {
        VStack {
            if phase == .execution {
                // Active Timer
                VStack(spacing: 8) {
                    Text(timeString)
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .minimumScaleFactor(0.8)
                        .foregroundColor(.primary)
                        .contentTransition(.numericText())
                    
                    Text(isTimeBound ? "Remaining" : "Elapsed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if isActive {
                        Circle()
                            .fill(theme?.accentColor ?? Color.green)
                            .frame(width: 8, height: 8)
                            .shadow(color: (theme?.accentColor ?? .green).opacity(0.5), radius: 4)
                    }
                }
            } else {
                // Static
                VStack(spacing: 8) {
                    Image(systemName: isTimeBound ? "clock.fill" : "stopwatch.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(theme?.accentColor ?? .blue)
                        .padding(12)
                        .background((theme?.accentColor ?? Color.blue).opacity(0.1), in: Circle())
                    
                    VStack(spacing: 4) {
                        Text(isTimeBound ? durationString : "Open")
                            .font(.system(size: 24, weight: .bold))
                        
                        Text(isTimeBound ? "Duration" : "Goal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 24)
        .background(.ultraThinMaterial) // Minimalist background
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        // Removed borders and heavy shadows
    }
}

// MARK: - Task Info Card (Weather & Start Time)
struct TaskInfoCard: View {
    var task: IntegratedTask
    
    // Computed properties for display
    private var dateString: String {
        guard let start = task.firstStartedAt else { return "Not Started" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: start)
    }
    
    private var startTimeString: String {
        guard let start = task.firstStartedAt else { return "--:--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: start)
    }
    
    private var endTimeString: String? {
        guard let end = task.completedAt else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: end)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Weather (Mock)
            HStack {
                Image(systemName: "sun.max.fill")
                    .font(.title2)
                    .foregroundStyle(.yellow)
                    .padding(8)
                    .background(Color.yellow.opacity(0.1), in: Circle())
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sunny")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text("24°C")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            // Date & Time
            VStack(alignment: .leading, spacing: 4) {
                if task.firstStartedAt == nil {
                    Text("Not Started")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(dateString)
                        .font(.title3)
                        .fontWeight(.bold)
                    
                    HStack(spacing: 4) {
                        Text(startTimeString)
                        if let end = endTimeString {
                            Text("-")
                            Text(end)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

// MARK: - Suggestions Card (Steps as Advice)
struct SuggestionsCard: View {
    var task: IntegratedTask
    var theme: TaskTheme? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                Text("Suggestions")
                    .font(.headline)
            }
            .padding(.horizontal, 4)
            
            if task.steps.isEmpty {
                Text("No specific suggestions for this task.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
            } else {
                // Full-width vertical list layout
                VStack(spacing: 12) {
                    ForEach(Array(task.steps.prefix(3).enumerated()), id: \.element.id) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            // 1. Number Badge
                            Text("\(index + 1)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Circle().fill((theme?.accentColor ?? Color.blue).opacity(0.8)))
                            
                            // 2. Text Content (Multiline support)
                            Text(step.title)
                                .font(.subheadline)
                                .lineLimit(nil) // Allow multiline
                                .fixedSize(horizontal: false, vertical: true)
                                .foregroundStyle(.primary.opacity(0.9))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.5))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

// MARK: - Bento Card (Refactored)
struct BentoCard: View {
    var icon: String
    var title: String
    var value: String
    var color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .padding(8)
                    .background(color.opacity(0.1), in: Circle())
                Spacer()
            }
            
            Spacer()
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(minHeight: 120)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}



// MARK: - Recording Mode
enum RecordingMode: String, CaseIterable {
    case transcript = "转文字"
    case audio = "存音频"
    
    var icon: String {
        switch self {
        case .transcript: return "text.bubble"
        case .audio: return "waveform"
        }
    }
}

// MARK: - Recording View
struct RecordingView: View {
    @Bindable var task: IntegratedTask
    @State private var speechService = SpeechRecognitionService.shared
    @State private var audioService = AudioRecordingService.shared
    private let photoService = PhotoCaptureService.shared
    
    @State private var showCameraPermissionAlert = false
    @State private var showSpeechPermissionAlert = false
    @State private var recordingBaseText: String = ""
    @State private var showRecordingSaved = false
    @State private var showPhotoPicker = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var recordingMode: RecordingMode = .transcript
    @State private var showAudioSaved = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How did it go?")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            // 文字输入框
            TextField("Write your thoughts...", text: $task.recordingText, axis: .vertical)
                .lineLimit(4...8)
                .padding()
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            
            // 语音转文字状态显示
            if speechService.isRecording && recordingMode == .transcript {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .shadow(color: .red.opacity(0.5), radius: 4)
                    
                    Text("Listening...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(speechService.transcript)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 4)
            }
            
            // 音频录制状态显示
            if audioService.isRecording && recordingMode == .audio {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .shadow(color: .red.opacity(0.5), radius: 4)
                    
                    Text("Recording \(AudioRecordingService.formatDuration(audioService.recordedDuration))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
                .padding(.horizontal, 4)
            }
            
            // 已保存的音频播放器
            if let audioData = task.recordingAudioData, !audioService.isRecording {
                AudioPlayerView(audioData: audioData, audioService: audioService)
            }
            
            // 录音保存确认提示
            if showRecordingSaved {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                    
                    Text("录音已保存到文字")
                        .font(.caption)
                        .foregroundColor(.green)
                    
                    Spacer()
                }
                .padding(.horizontal, 4)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            
            if showAudioSaved {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                    
                    Text("音频已保存")
                        .font(.caption)
                        .foregroundColor(.green)
                    
                    Spacer()
                }
                .padding(.horizontal, 4)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            
            // 录音模式选择
            Picker("录音模式", selection: $recordingMode) {
                ForEach(RecordingMode.allCases, id: \.self) { mode in
                    Label(mode.rawValue, systemImage: mode.icon)
                        .tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .disabled(speechService.isRecording || audioService.isRecording)
            
            // 操作按钮行
            HStack(spacing: 10) {
                // 语音/录音按钮
                Button(action: toggleRecording) {
                    HStack(spacing: 6) {
                        Image(systemName: recordingIcon)
                            .font(.system(size: 14, weight: .medium))
                        Text(recordingButtonText)
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(recordingButtonGradient)
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                
                // 拍照按钮 - 直接打开相机
                Button(action: capturePhoto) {
                    HStack(spacing: 6) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 14, weight: .medium))
                        Text("拍照")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        LinearGradient(
                            colors: [Color.blue.opacity(0.8), Color.blue.opacity(0.6)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                
                // 相册按钮 - 直接打开相册选择器
                Button(action: { showPhotoPicker = true }) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.fill")
                            .font(.system(size: 14, weight: .medium))
                        Text("相册")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        LinearGradient(
                            colors: [Color.teal.opacity(0.8), Color.teal.opacity(0.6)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                
                Spacer()
            }
            
            // 显示已拍摄的照片
            if !task.recordingPhotos.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Photos (\(task.recordingPhotos.count))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(0..<task.recordingPhotos.count, id: \.self) { index in
                                if let uiImage = UIImage(data: task.recordingPhotos[index]) {
                                    ZStack(alignment: .topTrailing) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 80, height: 80)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                        
                                        Button(action: {
                                            task.recordingPhotos.remove(at: index)
                                        }) {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundColor(.white)
                                                .background(Color.black.opacity(0.5))
                                                .clipShape(Circle())
                                        }
                                        .offset(x: 4, y: -4)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(24)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .alert("需要相机权限", isPresented: $showCameraPermissionAlert) {
            Button("去设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("取消", role: .cancel) { }
        } message: {
            Text("请在设置中开启相机权限，以便拍摄任务照片")
        }
        .alert("需要语音识别权限", isPresented: $showSpeechPermissionAlert) {
            Button("去设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("取消", role: .cancel) { }
        } message: {
            Text("请在设置中开启语音识别权限，以便将语音转为文字")
        }
        .photosPicker(
            isPresented: $showPhotoPicker,
            selection: $selectedPhotoItem,
            matching: .images
        )
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        task.recordingPhotos.append(data)
                    }
                }
                await MainActor.run {
                    selectedPhotoItem = nil
                }
            }
        }
        .onDisappear {
            // 清理所有录音状态
            if speechService.isRecording {
                speechService.stopRecording()
            }
            speechService.onTranscriptUpdate = nil
            speechService.onError = nil
            
            if audioService.isRecording {
                audioService.stopRecording()
            }
            audioService.stopPlayback()
        }
    }
    
    // MARK: - Computed Properties
    
    private var isRecordingActive: Bool {
        speechService.isRecording || audioService.isRecording
    }
    
    private var recordingIcon: String {
        if recordingMode == .transcript {
            return speechService.isRecording ? "stop.fill" : "mic.fill"
        } else {
            return audioService.isRecording ? "stop.fill" : "waveform"
        }
    }
    
    private var recordingButtonText: String {
        if recordingMode == .transcript {
            return speechService.isRecording ? "Stop" : "Voice"
        } else {
            return audioService.isRecording ? "Stop" : "Audio"
        }
    }
    
    private var recordingButtonGradient: LinearGradient {
        if recordingMode == .transcript {
            return speechService.isRecording
                ? LinearGradient(colors: [Color.red.opacity(0.8), Color.red.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
                : LinearGradient(colors: [Color.purple.opacity(0.8), Color.purple.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
        } else {
            return audioService.isRecording
                ? LinearGradient(colors: [Color.red.opacity(0.8), Color.red.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
                : LinearGradient(colors: [Color.orange.opacity(0.8), Color.orange.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
        }
    }
    
    // MARK: - Recording Actions
    
    private func toggleRecording() {
        if recordingMode == .transcript {
            toggleSpeechRecording()
        } else {
            toggleAudioRecording()
        }
    }
    
    private func toggleSpeechRecording() {
        if speechService.isRecording {
            // 关键修复：先读取最终 transcript，然后立即清除回调，再 stopRecording
            // 防止 stopRecording 中 cancel 触发的后续回调覆盖 task.recordingText
            let finalTranscript = speechService.transcript
            speechService.onTranscriptUpdate = nil
            speechService.onError = nil
            speechService.stopRecording()
            
            // 简化保存逻辑：直接基于 baseText 和 finalTranscript 拼接
            let trimmed = finalTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                let base = recordingBaseText.trimmingCharacters(in: .whitespacesAndNewlines)
                if base.isEmpty {
                    task.recordingText = trimmed
                } else if !task.recordingText.hasSuffix(trimmed) {
                    task.recordingText = base + "\n" + trimmed
                }
            }
            
            // 显示保存确认
            withAnimation {
                showRecordingSaved = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation {
                    showRecordingSaved = false
                }
            }
        } else {
            startSpeechRecording()
        }
    }
    
    private func startSpeechRecording() {
        speechService.checkAuthorizationStatus()
        
        switch speechService.authorizationStatus {
        case .authorized:
            do {
                recordingBaseText = task.recordingText
                speechService.resetTranscript()
                try speechService.startRecording()
                speechService.onTranscriptUpdate = { transcript in
                    if recordingBaseText.isEmpty {
                        task.recordingText = transcript
                    } else {
                        task.recordingText = recordingBaseText + "\n" + transcript
                    }
                }
            } catch {
                print("Failed to start recording: \(error.localizedDescription)")
            }
            
        case .notDetermined:
            Task {
                let status = await speechService.requestAuthorization()
                if status == .authorized {
                    await MainActor.run {
                        do {
                            recordingBaseText = task.recordingText
                            speechService.resetTranscript()
                            try speechService.startRecording()
                            speechService.onTranscriptUpdate = { transcript in
                                if recordingBaseText.isEmpty {
                                    task.recordingText = transcript
                                } else {
                                    task.recordingText = recordingBaseText + "\n" + transcript
                                }
                            }
                        } catch {
                            print("Failed to start recording: \(error.localizedDescription)")
                        }
                    }
                }
            }
            
        case .denied, .restricted:
            showSpeechPermissionAlert = true
            
        @unknown default:
            showSpeechPermissionAlert = true
        }
    }
    
    private func toggleAudioRecording() {
        if audioService.isRecording {
            // 停止录音并保存音频数据
            if let audioData = audioService.stopRecording(), !audioData.isEmpty {
                task.recordingAudioData = audioData
                
                withAnimation {
                    showAudioSaved = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation {
                        showAudioSaved = false
                    }
                }
            }
        } else {
            startAudioRecording()
        }
    }
    
    private func startAudioRecording() {
        do {
            try audioService.startRecording()
        } catch {
            print("Failed to start audio recording: \(error.localizedDescription)")
        }
    }
    
    private func capturePhoto() {
        photoService.checkCameraPermission()
        
        switch photoService.authorizationStatus {
        case .authorized:
            photoService.presentCameraWithSwiftUI { photoData in
                if let data = photoData {
                    task.recordingPhotos.append(data)
                }
            }
            
        case .notDetermined:
            Task {
                let status = await photoService.requestCameraPermission()
                if status == .authorized {
                    await MainActor.run {
                        photoService.presentCameraWithSwiftUI { photoData in
                            if let data = photoData {
                                task.recordingPhotos.append(data)
                            }
                        }
                    }
                }
            }
            
        case .denied, .restricted:
            showCameraPermissionAlert = true
            
        @unknown default:
            showCameraPermissionAlert = true
        }
    }
}

// MARK: - Audio Player View
struct AudioPlayerView: View {
    let audioData: Data
    let audioService: AudioRecordingService
    
    var body: some View {
        HStack(spacing: 12) {
            // 播放/暂停按钮
            Button(action: togglePlayback) {
                Image(systemName: audioService.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.purple)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Recorded Audio")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if audioService.isPlaying {
                    Text("\(AudioRecordingService.formatDuration(audioService.currentPlaybackTime)) / \(AudioRecordingService.formatDuration(audioService.recordedDuration))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                } else {
                    Text("Tap to play")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .padding(12)
        .background(Color.purple.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func togglePlayback() {
        if audioService.isPlaying {
            audioService.stopPlayback()
        } else {
            audioService.playRecordedAudio(data: audioData)
        }
    }
}

// MARK: - Execution Photo Capture View
struct ExecutionPhotoCaptureView: View {
    @Bindable var task: IntegratedTask
    private let photoService = PhotoCaptureService.shared
    
    @State private var showCameraPermissionAlert = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "camera.fill")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.blue)
                
                Text("Document Your Progress")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
                
                Spacer()
            }
            
            // 拍照按钮 - 直接调用相机
            Button(action: capturePhoto) {
                HStack(spacing: 12) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 24))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Take Photo")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Capture your work in progress")
                            .font(.system(size: 12))
                            .opacity(0.8)
                    }
                    
                    Spacer()
                }
                .foregroundColor(.white)
                .padding(16)
                .background(
                    LinearGradient(
                        colors: [Color.blue, Color.purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(PlainButtonStyle())
            .alert("需要相机权限", isPresented: $showCameraPermissionAlert) {
                Button("去设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("请在设置中开启相机权限，以便拍摄任务照片")
            }
            
            // 显示已拍摄的执行照片
            if !task.executionPhotos.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Captured Photos (\(task.executionPhotos.count))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(0..<task.executionPhotos.count, id: \.self) { index in
                                if let uiImage = UIImage(data: task.executionPhotos[index]) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 100, height: 100)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                        .overlay(
                                            Button(action: {
                                                task.executionPhotos.remove(at: index)
                                            }) {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.system(size: 20))
                                                    .foregroundColor(.white)
                                                    .background(Color.black.opacity(0.5))
                                                    .clipShape(Circle())
                                            }
                                            .padding(4),
                                            alignment: .topTrailing
                                        )
                                }
                            }
                        }
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding(24)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
    
    private func capturePhoto() {
        photoService.checkCameraPermission()
        
        switch photoService.authorizationStatus {
        case .authorized:
            photoService.presentCameraWithSwiftUI { photoData in
                if let data = photoData {
                    task.executionPhotos.append(data)
                }
            }
            
        case .notDetermined:
            Task {
                let status = await photoService.requestCameraPermission()
                if status == .authorized {
                    await MainActor.run {
                        photoService.presentCameraWithSwiftUI { photoData in
                            if let data = photoData {
                                task.executionPhotos.append(data)
                            }
                        }
                    }
                }
            }
            
        case .denied, .restricted:
            showCameraPermissionAlert = true
            
        @unknown default:
            showCameraPermissionAlert = true
        }
    }
}

// MARK: - Speech Recognition Sheet
struct SpeechRecognitionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var transcript: String = ""
    @State private var isRecording = false
    @State private var errorMessage: String?
    private let speechService = SpeechRecognitionService.shared
    
    var onTranscriptConfirmed: ((String) -> Void)?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                
                // 录音状态指示器
                ZStack {
                    Circle()
                        .fill(isRecording ? Color.red.opacity(0.15) : Color.purple.opacity(0.1))
                        .frame(width: 120, height: 120)
                        .scaleEffect(isRecording ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: isRecording)
                    
                    Button(action: toggleRecording) {
                        Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 36, weight: .medium))
                            .foregroundColor(isRecording ? .red : .purple)
                            .frame(width: 80, height: 80)
                            .background(
                                Circle()
                                    .fill(isRecording ? Color.red.opacity(0.2) : Color.purple.opacity(0.15))
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
                // 状态文字
                Text(isRecording ? "Listening..." : "Tap to speak")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                // 识别结果
                if !transcript.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Transcript")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                        
                        ScrollView {
                            Text(transcript)
                                .font(.body)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 200)
                        .background(Color(uiColor: .systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                    }
                }
                
                // 错误提示
                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                Spacer()
                
                // 确认按钮
                if !transcript.isEmpty {
                    Button(action: confirmTranscript) {
                        HStack {
                            Image(systemName: "checkmark")
                            Text("Use This Text")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [Color.purple, Color.purple.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
            .padding(.vertical, 20)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Voice Input")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        speechService.stopRecording()
                        dismiss()
                    }
                }
            }
            .onDisappear {
                speechService.stopRecording()
                speechService.onTranscriptUpdate = nil
            }
        }
    }
    
    private func toggleRecording() {
        if isRecording {
            speechService.stopRecording()
            isRecording = false
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        switch speechService.authorizationStatus {
        case .authorized:
            do {
                try speechService.startRecording()
                speechService.onTranscriptUpdate = { newTranscript in
                    transcript = newTranscript
                }
                isRecording = true
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
            
        case .notDetermined:
            Task {
                let status = await speechService.requestAuthorization()
                if status == .authorized {
                    await MainActor.run {
                        do {
                            try speechService.startRecording()
                            speechService.onTranscriptUpdate = { newTranscript in
                                transcript = newTranscript
                            }
                            isRecording = true
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                }
            }
            
        case .denied, .restricted:
            errorMessage = "语音识别权限被拒绝"
            
        @unknown default:
            errorMessage = "语音识别不可用"
        }
    }
    
    private func confirmTranscript() {
        speechService.stopRecording()
        if !transcript.isEmpty {
            onTranscriptConfirmed?(transcript)
        }
        dismiss()
    }
}
