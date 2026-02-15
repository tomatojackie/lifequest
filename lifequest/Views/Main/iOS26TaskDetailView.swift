import SwiftUI
import SwiftData

// MARK: - Scroll Offset Preference Key
struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Constants & Enums
private let kExpandedHeaderHeight: CGFloat = 320
private let kCollapsedHeaderHeight: CGFloat = 110 // Includes safe area + nav
private let kSegmentHeight: CGFloat = 64
private let kFabHeight: CGFloat = 80

// MARK: - Main View
struct iOS26TaskDetailView: View {
    @Bindable var task: IntegratedTask
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var scrollOffset: CGFloat = 0
    @Namespace private var animation
    
    // Derived heights
    private var headerHeight: CGFloat {
        let height = kExpandedHeaderHeight + scrollOffset
        return max(kCollapsedHeaderHeight + kSegmentHeight, height)
    }
    
    private var collapseProgress: Double {
        let totalRange = kExpandedHeaderHeight - (kCollapsedHeaderHeight + kSegmentHeight)
        let current = headerHeight - (kCollapsedHeaderHeight + kSegmentHeight)
        return 1.0 - (current / totalRange)
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            // 1. Background
            Color(uiColor: .systemGroupedBackground)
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
                        BentoGridContent(task: task, animation: animation)
                            .padding(.top, 20)
                            .padding(.bottom, 120) // Space for FAB
                    }
                    .padding(.horizontal, 16)
                }
            }
            .coordinateSpace(name: "scroll")
            .onPreferenceChange(ScrollOffsetKey.self) { value in
                // We clamp the offset to avoid over-expansion if needed,
                // but usually raw offset is fine for sticky behavior logic
                self.scrollOffset = min(0, value)
            }
            .ignoresSafeArea()
            
            // 3. Immersive Sticky Header
            ImmersiveHeaderView(
                task: task,
                height: headerHeight,
                collapseProgress: collapseProgress,
                animation: animation,
                onDismiss: { dismiss() }
            )
            .zIndex(100)
            
            // 4. Floating Action Button
            VStack {
                Spacer()
                FloatingActionButton(task: task) {
                    advancePhase()
                }
                .padding(.bottom, 20)
            }
            .zIndex(101)
        }
    }
    
    private func advancePhase() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            switch task.phase {
            case .preparation: task.phase = .execution
            case .execution: task.phase = .recording
            case .recording: task.phase = .completed
            case .completed: dismiss()
            }
        }
    }
}

// MARK: - Immersive Header
struct ImmersiveHeaderView: View {
    var task: IntegratedTask
    var height: CGFloat
    var collapseProgress: Double // 0.0 (expanded) -> 1.0 (collapsed)
    var animation: Namespace.ID
    var onDismiss: () -> Void
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Background Layer
            MeshGradientBackground(taskType: task.type)
                .frame(height: height)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0.8),
                            .init(color: .black.opacity(0.8), location: 0.95),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea()
            
            // Content Layer
            VStack(spacing: 0) {
                // Nav Bar Area
                ZStack {
                    // Back Button
                    HStack {
                        Button(action: onDismiss) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(12)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .padding(.leading, 16)
                        Spacer()
                    }
                    .padding(.top, 50) // Safe Area approx
                    
                    // Collapsed Title (Visible when progress > 0.5)
                    if collapseProgress > 0.6 {
                        Text(task.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding(.top, 50)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .frame(height: kCollapsedHeaderHeight)
                
                Spacer()
                
                // Expanded Hero Content (Fades out)
                if collapseProgress < 0.8 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.type.rawValue.uppercased())
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.white.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.ultraThinMaterial, in: Capsule())
                        
                        Text(task.title)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lineLimit(2)
                        
                        HStack(spacing: 16) {
                            Label("\(task.xpReward) XP", systemImage: "sparkles")
                            Label(task.rarity.rawValue, systemImage: "trophy")
                        }
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)
                    .opacity(1.0 - (collapseProgress * 1.5))
                }
                
                // Sticky Segmented Control
                StickySegmentedControl(currentPhase: task.phase, animation: animation)
                    .frame(height: kSegmentHeight)
                    .background(.ultraThinMaterial)
            }
        }
        .frame(height: height)
        .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
    }
}

// MARK: - Sticky Segmented Control
struct StickySegmentedControl: View {
    var currentPhase: TaskPhase
    var animation: Namespace.ID
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(TaskPhase.allCases.filter { $0 != .completed }, id: \.self) { phase in
                ZStack {
                    if phase == currentPhase {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.2))
                            .matchedGeometryEffect(id: "ActivePhase", in: animation)
                    }
                    
                    Text(phaseLabel(for: phase))
                        .font(.system(size: 15, weight: phase == currentPhase ? .semibold : .medium))
                        .foregroundStyle(phase == currentPhase ? .white : .white.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, 8)
    }
    
    private func phaseLabel(for phase: TaskPhase) -> String {
        switch phase {
        case .preparation: return "Prep"
        case .execution: return "Action"
        case .recording: return "Insight"
        case .completed: return "Done"
        }
    }
}

// MARK: - Bento Grid Content
struct BentoGridContent: View {
    var task: IntegratedTask
    var animation: Namespace.ID
    
    let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 16)
    ]
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            // 1. Dynamic Main Card (Based on Phase)
            GridRow {
                MainPhaseCard(task: task)
                    .gridCellColumns(2) // Span full width if 2 columns fit, or adaptive
            }
            
            // 2. Stat Cards
            BentoCard(
                icon: "clock.fill",
                title: "Duration",
                value: "45m",
                color: .blue
            )
            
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
    }
}

struct MainPhaseCard: View {
    var task: IntegratedTask
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: iconForPhase(task.phase))
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                
                Text(titleForPhase(task.phase))
                    .font(.title3)
                    .fontWeight(.bold)
                
                Spacer()
            }
            
            // Dynamic Content
            Group {
                switch task.phase {
                case .preparation:
                    PreparationView(task: task)
                case .execution:
                    ExecutionView(task: task)
                case .recording:
                    RecordingView(task: task)
                case .completed:
                    Text("Task Completed!")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    private func iconForPhase(_ phase: TaskPhase) -> String {
        switch phase {
        case .preparation: return "checklist"
        case .execution: return "play.fill"
        case .recording: return "pencil.and.outline"
        case .completed: return "checkmark.circle.fill"
        }
    }
    
    private func titleForPhase(_ phase: TaskPhase) -> String {
        switch phase {
        case .preparation: return "Preparation Checklist"
        case .execution: return "Current Session"
        case .recording: return "Reflect & Record"
        case .completed: return "Summary"
        }
    }
}

// Sub-views for MainPhaseCard
struct PreparationView: View {
    @Bindable var task: IntegratedTask
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if task.steps.isEmpty {
                Text("No preparation steps defined.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach($task.steps) { $step in
                    Toggle(isOn: $step.isCompleted) {
                        Text(step.title)
                            .font(.body)
                            .strikethrough(step.isCompleted)
                            .foregroundStyle(step.isCompleted ? .secondary : .primary)
                    }
                    .toggleStyle(ChecklistToggleStyle())
                }
            }
        }
    }
}

struct ChecklistToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(configuration.isOn ? .green : .gray)
                .font(.title3)
            
            configuration.label
            
            Spacer()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.snappy) {
                configuration.isOn.toggle()
            }
        }
    }
}

struct ExecutionView: View {
    var task: IntegratedTask
    @State private var progress: Double = 0.0
    
    var body: some View {
        VStack(spacing: 20) {
            // Simplified Timer/Progress Placeholder
            ZStack {
                Circle()
                    .stroke(.tertiary, lineWidth: 8)
                
                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(
                        LinearGradient(colors: [.blue, .cyan], startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                
                VStack {
                    Text("24:00")
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                    Text("Remaining")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 150)
            
            if task.type == .running {
                HStack(spacing: 20) {
                    VStack {
                        Text("5'30\"")
                            .font(.headline)
                        Text("Pace")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Divider()
                    VStack {
                        Text("145")
                            .font(.headline)
                        Text("BPM")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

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
    }
}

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
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Floating Action Button
struct FloatingActionButton: View {
    var task: IntegratedTask
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(buttonLabel)
                    .font(.headline)
                    .fontWeight(.bold)
                
                Image(systemName: "arrow.right")
                    .font(.headline)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 32)
            .padding(.vertical, 16)
            .background(
                LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(Capsule())
            .shadow(color: .blue.opacity(0.4), radius: 12, x: 0, y: 6)
        }
    }
    
    private var buttonLabel: String {
        switch task.phase {
        case .preparation: return "Start Quest"
        case .execution: return "Complete Session"
        case .recording: return "Save Insight"
        case .completed: return "Done"
        }
    }
}

// MARK: - Mesh Gradient Background (Simulated)
struct MeshGradientBackground: View {
    var taskType: TaskType
    @State private var animate = false
    
    var body: some View {
        ZStack {
            // Base Color
            baseColor.ignoresSafeArea()
            
            // Animated Orbs
            GeometryReader { proxy in
                ZStack {
                    Circle()
                        .fill(accentColor1)
                        .blur(radius: 80)
                        .frame(width: 300, height: 300)
                        .position(x: animate ? proxy.size.width * 0.8 : proxy.size.width * 0.2,
                                  y: animate ? proxy.size.height * 0.2 : proxy.size.height * 0.8)
                    
                    Circle()
                        .fill(accentColor2)
                        .blur(radius: 80)
                        .frame(width: 250, height: 250)
                        .position(x: animate ? proxy.size.width * 0.2 : proxy.size.width * 0.8,
                                  y: animate ? proxy.size.height * 0.8 : proxy.size.height * 0.2)
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 10).repeatForever(autoreverses: true)) {
                animate.toggle()
            }
        }
    }
    
    var baseColor: Color {
        switch taskType {
        case .reading: return Color(hex: "1a1a2e") // Dark Blue
        case .running: return Color(hex: "2d1b2e") // Dark Purple
        case .creative: return Color(hex: "0f2027") // Dark Cyan
        default: return Color(hex: "203a43")
        }
    }
    
    var accentColor1: Color {
        switch taskType {
        case .reading: return .blue.opacity(0.5)
        case .running: return .orange.opacity(0.5)
        case .creative: return .purple.opacity(0.5)
        default: return .teal.opacity(0.5)
        }
    }
    
    var accentColor2: Color {
        switch taskType {
        case .reading: return .purple.opacity(0.5)
        case .running: return .red.opacity(0.5)
        case .creative: return .pink.opacity(0.5)
        default: return .green.opacity(0.5)
        }
    }
}


