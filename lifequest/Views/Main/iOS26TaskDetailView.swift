import SwiftUI
import SwiftData
import Combine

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
        case .completed: return "xmark" // Close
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
    
    private func getFabIcon() -> String {
        switch task.phase {
        case .preparation:
            return "play.fill"
        case .execution:
            if isTimeBound {
                if timeRemaining <= 0 {
                    return "checkmark"
                } else {
                    return isTimerActive ? "pause.fill" : "play.fill"
                }
            } else {
                return isTimerActive ? "pause.fill" : "play.fill"
            }
        case .recording:
            return "checkmark"
        case .completed:
            return "xmark"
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



// MARK: - Recording View
struct RecordingView: View {
    @Bindable var task: IntegratedTask
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How did it go?")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            TextField("Write your thoughts...", text: $task.recordingText, axis: .vertical)
                .lineLimit(4...8)
                .padding()
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(24)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}
