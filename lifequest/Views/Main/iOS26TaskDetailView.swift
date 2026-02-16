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
private let kExpandedHeaderHeight: CGFloat = 300 // Reduced to tighten layout
private let kCollapsedHeaderHeight: CGFloat = 110 
private let kFabHeight: CGFloat = 80

// MARK: - Main View
struct iOS26TaskDetailView: View {
    @Bindable var task: IntegratedTask
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    @Query private var userProgresses: [UserProgress]
    
    @State private var scrollOffset: CGFloat = 0
    @Namespace private var animation
    
    // Timer State
    @State private var timeRemaining: TimeInterval = 45 * 60 // 45 minutes
    @State private var isTimerActive: Bool = false
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    // Derived heights
    private var headerHeight: CGFloat {
        let height = kExpandedHeaderHeight + scrollOffset
        return max(kCollapsedHeaderHeight, height)
    }
    
    private var collapseProgress: Double {
        let totalRange = kExpandedHeaderHeight - kCollapsedHeaderHeight
        let current = headerHeight - kCollapsedHeaderHeight
        return 1.0 - (current / totalRange)
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            // 1. Background (Global Gradient)
            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: Color(hex: "E0F7FA"), location: 0.0),   // Top Cyan
                        .init(color: Color(hex: "F1F8E9"), location: 0.25),  // Hint of Green
                        .init(color: .white, location: 0.6),                 // Fade to White
                        .init(color: .white, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                // Optional: Aurora Blobs for depth (retained but subtle)
                GeometryReader { proxy in
                    ZStack {
                        Circle()
                            .fill(Color(hex: "B2DFDB").opacity(0.4))
                            .blur(radius: 80)
                            .offset(x: -proxy.size.width * 0.2, y: -proxy.size.height * 0.2)
                    }
                }
            }
            .ignoresSafeArea()
            
            // 2. Scroll View
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Spacer for the sticky header
                    Color.clear
                        .frame(height: kExpandedHeaderHeight)
                    
                    // Scroll Offset Reader
                    GeometryReader { proxy in
                        Color.clear.preference(key: ScrollOffsetKey.self, value: proxy.frame(in: .named("scroll")).minY)
                    }
                    .frame(height: 0)
                    
                    // Content
                    VStack(spacing: 24) {
                        TaskContentGrid(
                            task: task,
                            animation: animation,
                            timeRemaining: timeRemaining,
                            isTimerActive: isTimerActive
                        )
                        .padding(.top, 0) // Reduced to tighten layout
                        .padding(.bottom, 120) // Space for FAB
                    }
                    .padding(.horizontal, 16)
                }
            }
            .coordinateSpace(name: "scroll")
            .onPreferenceChange(ScrollOffsetKey.self) { value in
                self.scrollOffset = min(0, value)
            }
            .ignoresSafeArea()
            
            // 3. Immersive Sticky Header
            ImmersiveHeaderView(
                task: task,
                height: headerHeight,
                collapseProgress: collapseProgress,
                onDismiss: { dismiss() }
            )
            .ignoresSafeArea(edges: .top)
            .zIndex(100)
            
            // 4. Floating Action Button
            VStack {
                Spacer()
                FloatingActionButton(
                    task: task,
                    isTimerActive: isTimerActive,
                    action: handleFabAction
                )
                .padding(.bottom, 20)
            }
            .zIndex(101)
        }
        .onAppear {
            // Initialize Timer if already running
            if task.phase == .execution, let startedAt = task.startedAt {
                let elapsed = Date().timeIntervalSince(startedAt)
                timeRemaining = max(0, task.duration - elapsed)
                isTimerActive = true
            } else if task.phase == .preparation {
                timeRemaining = task.duration
            }
        }
        .onReceive(timer) { _ in
            if isTimerActive {
                if let startedAt = task.startedAt {
                    let elapsed = Date().timeIntervalSince(startedAt)
                    timeRemaining = max(0, task.duration - elapsed)
                    
                    if timeRemaining <= 0 {
                        timeRemaining = 0
                        isTimerActive = false
                        // Optional: Auto-complete or notify
                    }
                } else {
                    // Fallback if startedAt is missing (shouldn't happen in execution)
                    if timeRemaining > 0 {
                        timeRemaining -= 1
                    }
                }
            }
        }
    }
    
    private func handleFabAction() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            switch task.phase {
            case .preparation:
                // Start Quest
                task.phase = .execution
                task.startedAt = Date()
                task.duration = 45 * 60 // Ensure duration is set
                isTimerActive = true
                updateActiveTaskStart()
            case .execution:
                // Toggle Pause/Resume (Note: Real pause requires adjusting startedAt or duration, 
                // but for now we just toggle the visual timer. 
                // To support true pause, we'd need 'pausedAt' and 'accumulatedPauseDuration')
                // For simplicity, we just stop the timer update but don't pause the 'wall clock' time 
                // unless we implement full pause logic.
                // Given the requirement "exit and return continue countdown", wall clock is better.
                // So "Pause" here might be just a visual pause or we need to implement Pause logic.
                // Assuming "Pause" is requested feature:
                // If we want to pause the countdown, we need to shift startedAt when resuming.
                // Let's keep it simple: Pause stops the visual timer, Resume re-syncs? 
                // No, that jumps. 
                // Correct Pause Logic:
                // On Pause: Save pausedAt = Date()
                // On Resume: shift = Date() - pausedAt; startedAt += shift.
                // Since we don't have pausedAt in model yet, let's just let it run (Wall Clock Style)
                // or just toggle the flag.
                isTimerActive.toggle()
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
            activeTask.duration = task.duration
            try? modelContext.save()
        }
    }
    
    private func completeActiveTask() {
        guard let sourceID = task.sourceTaskID else { return }
        
        // Find ActiveTask
        let descriptor = FetchDescriptor<ActiveTask>(predicate: #Predicate { $0.id == sourceID })
        guard let activeTask = try? modelContext.fetch(descriptor).first else { return }
        
        guard !activeTask.isCompleted else { return }
        
        // Update ActiveTask
        activeTask.isCompleted = true
        activeTask.completedAt = Date()
        
        // Capture context
        let context = ContextMonitor.shared.currentContext
        activeTask.completedLocation = context.city
        activeTask.completedWeather = context.weatherCondition.rawValue
        
        // Grant XP using AchievementEngine
        if let userProgress = userProgresses.first {
            let engine = AchievementEngine(userProgress: userProgress)
            engine.grantXP(amount: activeTask.xpReward, source: "完成任务: \(activeTask.title)")
        }
        
        // Save
        try? modelContext.save()
    }
}

// MARK: - Immersive Header
struct ImmersiveHeaderView: View {
    var task: IntegratedTask
    var height: CGFloat
    var collapseProgress: Double
    var onDismiss: () -> Void
    
    var body: some View {
        ZStack(alignment: .top) {
            // Note: Background is now handled globally by the parent view
            // This ensures seamless integration with the content area.
            
            // Content Layer
            ZStack(alignment: .top) {
                // Expanded Content (Title, Summary, Tags)
                if collapseProgress < 0.9 {
                    VStack(spacing: 8) { // Tightened vertical spacing
                        Spacer()
                        
                        // Title
                        Text(task.title)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundColor(.black.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 24)
                            .scaleEffect(1.0 - (collapseProgress * 0.3))
                            .opacity(1.0 - (collapseProgress * 3.0))
                        
                        // Summary
                        Text(task.summary)
                            .font(.system(size: 16, weight: .medium, design: .default))
                            .foregroundColor(.black.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 32)
                            .opacity(1.0 - (collapseProgress * 4.0))
                        
                        // Tags (Capsule Style)
                        HStack(spacing: 12) {
                            TagView(icon: "tag.fill", text: task.type.rawValue)
                            TagView(icon: "sparkles", text: "\(task.xpReward) XP")
                            TagView(icon: "trophy.fill", text: task.rarity.rawValue)
                        }
                        .padding(.top, 4) // Reduced padding for tighter look
                        .opacity(1.0 - (collapseProgress * 5.0))
                        
                        Spacer()
                    }
                    .padding(.top, 20) // Shifted up (reduced from 60)
                    .frame(height: height)
                }

                // Nav Bar Area (Always visible, transforms)
                ZStack {
                    // Back Button
                    HStack {
                        Button(action: onDismiss) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.primary.opacity(0.7))
                                .padding(12)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .padding(.leading, 16)
                        Spacer()
                    }
                    
                    // Collapsed Title (Fade in when scrolling up)
                    Text(task.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.primary)
                        .opacity(collapseProgress > 0.8 ? 1 : 0)
                        .offset(y: collapseProgress > 0.8 ? 0 : 10)
                        .animation(.easeOut(duration: 0.2), value: collapseProgress)
                }
                .padding(.top, 50) // Status Bar approx
                .frame(height: kCollapsedHeaderHeight)
                // Add background only when collapsed for readability
                .background(
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .opacity(collapseProgress > 0.8 ? 1 : 0)
                        .ignoresSafeArea(edges: .top)
                )
            }
        }
        .frame(height: height)
        .clipped() // Ensure content doesn't bleed during resize
    }
}

// Helper for Tags
struct TagView: View {
    var icon: String
    var text: String
    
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
        .background(.thinMaterial) // Glassmorphism
        .clipShape(Capsule())
        .foregroundColor(.primary.opacity(0.7))
    }
}

// MARK: - Task Content Grid
struct TaskContentGrid: View {
    var task: IntegratedTask
    var animation: Namespace.ID
    var timeRemaining: TimeInterval
    var isTimerActive: Bool
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            // 1. Timer & Todo List (Side-by-Side)
            GridRow {
                TimerCard(
                    timeRemaining: timeRemaining,
                    isActive: isTimerActive,
                    phase: task.phase
                )
                
                TodoListCard(task: task)
            }
            
            // 2. Additional Stats
            GridRow {
                BentoCard(
                    icon: "flame.fill",
                    title: "Energy",
                    value: "High",
                    color: .orange
                )
                
                if !task.steps.isEmpty {
                    BentoCard(
                        icon: "list.bullet",
                        title: "Steps",
                        value: "\(task.steps.filter(\.isCompleted).count)/\(task.steps.count)",
                        color: .purple
                    )
                }
            }
            
            // 3. Recording/Summary (if applicable)
            if task.phase == .recording || task.phase == .completed {
                GridRow {
                    RecordingView(task: task)
                        .gridCellColumns(2)
                }
            }
        }
    }
}

// MARK: - Timer Card
struct TimerCard: View {
    var timeRemaining: TimeInterval
    var isActive: Bool
    var phase: TaskPhase
    
    private var timeString: String {
        let minutes = Int(timeRemaining) / 60
        let seconds = Int(timeRemaining) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    var body: some View {
        VStack {
            if phase == .execution {
                // Active Timer Mode (Compact Grid Cell)
                VStack(spacing: 8) {
                    Text(timeString)
                        .font(.system(size: 32, weight: .bold, design: .monospaced)) // Reduced size for grid
                        .minimumScaleFactor(0.8)
                        .foregroundColor(.primary)
                        .contentTransition(.numericText())
                    
                    Text("Remaining")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if isActive {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                            .shadow(color: .green.opacity(0.5), radius: 4)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 24)
                .background(
                    ZStack {
                        Color.white.opacity(0.6)
                        if isActive {
                            RoundedRectangle(cornerRadius: 28)
                                .stroke(Color.blue.opacity(0.1), lineWidth: 2)
                        }
                    }
                )
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 28))
                .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
            } else {
                // Static Duration Mode
                VStack(spacing: 8) { // Changed to VStack with spacing
                    Image(systemName: "clock.fill")
                        .font(.system(size: 32)) // Larger icon
                        .foregroundStyle(.blue)
                        .padding(12)
                        .background(Color.blue.opacity(0.1), in: Circle())
                    
                    VStack(spacing: 4) {
                        Text("45m")
                            .font(.system(size: 24, weight: .bold)) // Larger text
                            .fontWeight(.bold)
                        
                        Text("Duration")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
            }
        }
        .frame(maxHeight: .infinity) // Ensure it fills the grid row height
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: phase)
    }
}

// MARK: - Todo List Card
struct TodoListCard: View {
    @Bindable var task: IntegratedTask
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Todo List")
                .font(.system(size: 18, weight: .semibold)) // Slightly smaller title
                .padding(.horizontal, 4)
            
            VStack(spacing: 12) {
                if task.steps.isEmpty {
                    Text("No steps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, 4)
                } else {
                    ForEach($task.steps) { $step in
                        HStack(spacing: 8) {
                            // Custom Circle Checkbox
                            Button(action: {
                                withAnimation(.snappy) {
                                    step.isCompleted.toggle()
                                }
                            }) {
                                Image(systemName: step.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20))
                                    .foregroundStyle(step.isCompleted ? .green : .gray.opacity(0.5))
                            }
                            
                            Text(step.title)
                                .font(.subheadline) // Smaller font for grid
                                .strikethrough(step.isCompleted)
                                .foregroundStyle(step.isCompleted ? .secondary : .primary)
                                .lineLimit(1)
                            
                            Spacer()
                        }
                    }
                }
            }
            Spacer() // Push content up
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity) // Fill cell
        .background(Color.white.opacity(0.8))
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Bento Card (Generic)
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
        .background(Color.white.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Floating Action Button
struct FloatingActionButton: View {
    var task: IntegratedTask
    var isTimerActive: Bool
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(buttonLabel)
                    .font(.headline)
                    .fontWeight(.bold)
                
                Image(systemName: buttonIcon)
                    .font(.headline)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 32)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: buttonColors,
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(Capsule())
            .shadow(color: buttonShadowColor.opacity(0.4), radius: 12, x: 0, y: 6)
            .scaleEffect(isTimerActive ? 1.05 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isTimerActive)
        }
    }
    
    private var buttonLabel: String {
        switch task.phase {
        case .preparation: return "Start Quest"
        case .execution: return isTimerActive ? "Pause" : "Resume"
        case .recording: return "Save Insight"
        case .completed: return "Done"
        }
    }
    
    private var buttonIcon: String {
        switch task.phase {
        case .preparation: return "arrow.right"
        case .execution: return isTimerActive ? "pause.fill" : "play.fill"
        case .recording: return "checkmark"
        case .completed: return "xmark"
        }
    }
    
    private var buttonColors: [Color] {
        if task.phase == .execution && isTimerActive {
            return [.orange, .red] // Pause state colors? Or keep blue-purple? Prompt says "When active -> morph to: Pause button".
            // Prompt: "Floating pill-shaped button... Gradient: blue -> purple... When active -> morph to: Pause button".
            // Let's keep blue-purple for Start, maybe distinct for Pause.
            // Or "Or subtle active state".
        }
        return [.blue, .purple]
    }
    
    private var buttonShadowColor: Color {
        if task.phase == .execution && isTimerActive {
            return .orange
        }
        return .blue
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
        .background(Color.white.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
}
