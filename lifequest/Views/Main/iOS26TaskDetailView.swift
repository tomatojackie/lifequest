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
private let kHeroHeight: CGFloat = 280 // Reduced by ~30% from 380 to be more of a "Header Panel"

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
    @State private var elapsedTime: TimeInterval = 0 // For Stopwatch mode
    @State private var isTimerActive: Bool = false
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    // Timer Mode Logic
    private var isTimeBound: Bool {
        return task.type == .reading || task.type == .creative || task.type == .music
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            // 0. Global Background
            Color(hex: "F8F9FA")
                .ignoresSafeArea()
            
            // 1. Unified Scroll View
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Hero Section (Functional Header)
                    HeroSection(task: task, height: kHeroHeight)
                    
                    // Bento Grid Content
                    VStack(spacing: 24) {
                        TaskContentGrid(
                            task: task,
                            animation: animation,
                            timeRemaining: timeRemaining,
                            elapsedTime: elapsedTime,
                            isTimerActive: isTimerActive,
                            isTimeBound: isTimeBound
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24) // Reduced gap
                    .padding(.bottom, 120) // Space for FAB
                }
            }
            .coordinateSpace(name: "scroll")
            .ignoresSafeArea(edges: .top)
            
            // 2. Back Button (Overlay)
            VStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(12)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .padding(.leading, 16)
                    Spacer()
                }
                Spacer()
            }
            .padding(.top, 60)
            .zIndex(100)
            
            // 3. Floating Action Button (Overlay)
            VStack {
                Spacer()
                FloatingActionButton(
                    task: task,
                    isTimerActive: isTimerActive,
                    isTimeBound: isTimeBound,
                    timeRemaining: timeRemaining,
                    action: handleFabAction
                )
                .padding(.bottom, 20)
            }
            .zIndex(99)
        }
        .onAppear {
            initializeTimer()
        }
        .onReceive(timer) { _ in
            handleTimerTick()
        }
    }
    
    // MARK: - Logic Helpers
    private func initializeTimer() {
        if task.phase == .execution, let startedAt = task.startedAt {
            let elapsed = Date().timeIntervalSince(startedAt)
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
                let elapsed = Date().timeIntervalSince(startedAt)
                
                if isTimeBound {
                    timeRemaining = max(0, task.duration - elapsed)
                    if timeRemaining <= 0 {
                        timeRemaining = 0
                        isTimerActive = false
                    }
                } else {
                    elapsedTime = elapsed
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
                if isTimeBound {
                    task.duration = max(task.duration, 60)
                }
                isTimerActive = true
                updateActiveTaskStart()
            case .execution:
                if isTimeBound {
                    if timeRemaining <= 0 {
                        task.phase = .recording
                    } else {
                        isTimerActive.toggle()
                    }
                } else {
                    task.phase = .recording
                    isTimerActive = false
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
            activeTask.duration = task.duration
            try? modelContext.save()
        }
    }
    
    private func completeActiveTask() {
        guard let sourceID = task.sourceTaskID else { return }
        let descriptor = FetchDescriptor<ActiveTask>(predicate: #Predicate { $0.id == sourceID })
        guard let activeTask = try? modelContext.fetch(descriptor).first else { return }
        guard !activeTask.isCompleted else { return }
        
        activeTask.isCompleted = true
        activeTask.completedAt = Date()
        
        let context = ContextMonitor.shared.currentContext
        activeTask.completedLocation = context.city
        activeTask.completedWeather = context.weatherCondition.rawValue
        
        if let userProgress = userProgresses.first {
            let engine = AchievementEngine(userProgress: userProgress)
            engine.grantXP(amount: activeTask.xpReward, source: "完成任务: \(activeTask.title)")
        }
        
        try? modelContext.save()
    }
}

// MARK: - Hero Section
struct HeroSection: View {
    var task: IntegratedTask
    var height: CGFloat
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // 1. Background (Rounded + Mesh Gradient + Melt Effect)
            ZStack {
                // Base Gradient
                LinearGradient(
                    colors: [
                        Color(hex: "00695C"),
                        Color(hex: "4DB6AC"),
                        Color(hex: "A7FFEB")
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Aurora Blobs
                GeometryReader { proxy in
                    ZStack {
                        Circle()
                            .fill(Color(hex: "80CBC4").opacity(0.4))
                            .blur(radius: 60)
                            .offset(x: -proxy.size.width * 0.2, y: -proxy.size.height * 0.2)
                        
                        Circle()
                            .fill(Color(hex: "69F0AE").opacity(0.3))
                            .blur(radius: 50)
                            .offset(x: proxy.size.width * 0.3, y: proxy.size.height * 0.1)
                    }
                }
                
                // Subtle Noise
                Rectangle()
                    .fill(Color.black.opacity(0.02))
                    .blendMode(.overlay)
            }
            // Mask for "Melting" effect at the bottom
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0.8),
                        .init(color: .black.opacity(0.0), location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(
                .rect(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 40,
                    bottomTrailingRadius: 40,
                    topTrailingRadius: 0
                )
            )
            
            // 2. Content
            VStack(spacing: 8) {
                Spacer()
                
                VStack(spacing: 8) {
                    // Title
                    Text(task.title)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.95))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 24)
                    
                    // Summary
                    Text(task.summary)
                        .font(.system(size: 16, weight: .medium, design: .default))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 32)
                    
                    // Tags
                    HStack(spacing: 12) {
                        TagView(icon: "tag.fill", text: task.type.rawValue, isDark: true)
                        TagView(icon: "sparkles", text: "\(task.xpReward) XP", isDark: true)
                        TagView(icon: "trophy.fill", text: task.rarity.rawValue, isDark: true)
                    }
                    .padding(.top, 12)
                }
                .padding(.bottom, 40) // Raised up
                // Interaction: Scroll Transition
                .scrollTransition { content, phase in
                    content
                        .opacity(phase.isIdentity ? 1 : 0)
                        .scaleEffect(phase.isIdentity ? 1 : 0.9)
                        .blur(radius: phase.isIdentity ? 0 : 5)
                }
            }
        }
        .frame(height: height)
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
    var task: IntegratedTask
    var animation: Namespace.ID
    var timeRemaining: TimeInterval
    var elapsedTime: TimeInterval
    var isTimerActive: Bool
    var isTimeBound: Bool
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            // 1. Timer & Todo List
            GridRow {
                TimerCard(
                    timeRemaining: timeRemaining,
                    elapsedTime: elapsedTime,
                    isActive: isTimerActive,
                    phase: task.phase,
                    isTimeBound: isTimeBound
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
                        value: "\(task.steps.filter { $0.isCompleted }.count)/\(task.steps.count)",
                        color: .purple
                    )
                }
            }
            
            // 3. Recording
            if task.phase == .recording || task.phase == .completed {
                GridRow {
                    RecordingView(task: task)
                        .gridCellColumns(2)
                }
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
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                            .shadow(color: .green.opacity(0.5), radius: 4)
                    }
                }
            } else {
                // Static
                VStack(spacing: 8) {
                    Image(systemName: isTimeBound ? "clock.fill" : "stopwatch.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.blue)
                        .padding(12)
                        .background(Color.blue.opacity(0.1), in: Circle())
                    
                    VStack(spacing: 4) {
                        Text(isTimeBound ? "45m" : "Open")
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

// MARK: - Todo List Card (Refactored)
struct TodoListCard: View {
    @Bindable var task: IntegratedTask
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Todo List")
                .font(.system(size: 18, weight: .semibold))
                .padding(.horizontal, 4)
            
            VStack(spacing: 12) {
                if task.steps.isEmpty {
                    Text("No steps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach($task.steps) { $step in
                        HStack(spacing: 8) {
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
                                .font(.subheadline)
                                .strikethrough(step.isCompleted)
                                .foregroundStyle(step.isCompleted ? .secondary : .primary)
                                .lineLimit(1)
                            
                            Spacer()
                        }
                    }
                }
            }
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

// MARK: - Floating Action Button
struct FloatingActionButton: View {
    var task: IntegratedTask
    var isTimerActive: Bool
    var isTimeBound: Bool
    var timeRemaining: TimeInterval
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
                ZStack {
                    // Blur Effect for button background
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .opacity(0.3)
                    
                    LinearGradient(
                        colors: buttonColors,
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }
            )
            .clipShape(Capsule())
            .shadow(color: buttonShadowColor.opacity(0.3), radius: 12, x: 0, y: 6)
            .scaleEffect(isTimerActive ? 1.05 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isTimerActive)
        }
        .padding(4)
        .background(
            // Outer Blur Glow
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 10)
        )
        .clipShape(Capsule())
    }
    
    private var buttonLabel: String {
        switch task.phase {
        case .preparation: return "Start Quest"
        case .execution:
            if isTimeBound {
                if timeRemaining <= 0 { return "Complete Task" }
                return isTimerActive ? "Pause" : "Resume"
            } else {
                return "Complete Task"
            }
        case .recording: return "Save Insight"
        case .completed: return "Done"
        }
    }
    
    private var buttonIcon: String {
        switch task.phase {
        case .preparation: return "arrow.right"
        case .execution:
            if isTimeBound {
                if timeRemaining <= 0 { return "checkmark.circle.fill" }
                return isTimerActive ? "pause.fill" : "play.fill"
            } else {
                return "flag.checkered"
            }
        case .recording: return "checkmark"
        case .completed: return "xmark"
        }
    }
    
    private var buttonColors: [Color] {
        if task.phase == .execution {
            if isTimeBound && timeRemaining <= 0 {
                return [.green, .mint]
            }
            if !isTimeBound {
                return [.blue, .cyan]
            }
            if isTimerActive {
                return [.orange, .red]
            }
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
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}
