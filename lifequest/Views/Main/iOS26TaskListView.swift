// MARK: - iOS26TaskListView.swift
import SwiftUI
import SwiftData

// MARK: - 1. Main Dashboard View
struct iOS26TaskListView: View {
    // Dependencies
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ActiveTask.createdAt, order: .reverse) private var activeTasks: [ActiveTask]
    
    // State for UI
    @State private var tasks: [IntegratedTask] = []
    @State private var selectedTask: IntegratedTask?
    
    // Dependencies
    @Query private var userProgresses: [UserProgress]
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background: Minimalist High-End Light Theme
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Header
                        DashboardHeaderView()
                            .padding(.top, 20)
                            .padding(.bottom, 10)
                        
                        // Task Cards
                        if tasks.isEmpty {
                            ContentUnavailableView("No Active Tasks", systemImage: "list.bullet.rectangle.portrait")
                                .foregroundStyle(.secondary)
                                .padding(.top, 40)
                        } else {
                            LazyVStack(spacing: 16) {
                                ForEach(tasks) { task in
                                    TaskCardView(task: task)
                                        .onTapGesture {
                                            selectedTask = task
                                        }
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button {
                                                completeTask(task)
                                            } label: {
                                                Label("Complete", systemImage: "checkmark.circle.fill")
                                            }
                                            .tint(.green)
                                        }
                                        .swipeActions(edge: .leading) {
                                            Button {
                                                // Edit or other action
                                            } label: {
                                                Label("Edit", systemImage: "pencil")
                                            }
                                            .tint(.blue)
                                        }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 40)
                        }
                    }
                }
                .refreshable {
                    await refreshTasks()
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                loadTasks()
            }
            .onChange(of: activeTasks) {
                loadTasks()
            }
            .sheet(item: $selectedTask) { task in
                iOS26TaskDetailView(task: task)
            }
        }
    }
    
    // Logic
    private func loadTasks() {
        if activeTasks.isEmpty {
            // Use Mocks for Demo if no real data
            tasks = TaskFactory.createMockTasks()
        } else {
            // Map real tasks
            // Ensure we deduplicate or map correctly. 
            // Assuming 1 ActiveTask = 1 IntegratedTask.
            tasks = activeTasks.map { TaskFactory.from(activeTask: $0) }
        }
    }
    
    private func refreshTasks() async {
        // Simulate refresh
        try? await Task.sleep(nanoseconds: 500_000_000)
        loadTasks()
    }
    
    private func completeTask(_ task: IntegratedTask) {
        withAnimation {
            if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                tasks[index].phase = .completed
                tasks[index].progress = 1.0
                
                // Update persistent store
                if let sourceID = task.sourceTaskID {
                    // Find ActiveTask
                    let descriptor = FetchDescriptor<ActiveTask>(predicate: #Predicate { $0.id == sourceID })
                    if let activeTask = try? modelContext.fetch(descriptor).first {
                        activeTask.isCompleted = true
                        activeTask.completedAt = Date()
                        
                        // Capture context
                        let context = ContextMonitor.shared.currentContext
                        activeTask.completedLocation = context.city
                        activeTask.completedWeather = context.weatherCondition.rawValue
                        
                        // Grant XP
                        if let userProgress = userProgresses.first {
                            let engine = AchievementEngine(userProgress: userProgress)
                            engine.grantXP(amount: activeTask.xpReward, source: "完成任务: \(activeTask.title)")
                        }
                        
                        try? modelContext.save()
                    }
                }
            }
        }
    }
}

// MARK: - 2. UI Components

struct DashboardHeaderView: View {
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date(), format: .dateTime.weekday(.wide).month().day())
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                
                Text("Today's Quest")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.primary)
            }
            Spacer()
            
            // User Avatar or Profile Link
            // Could be a navigation link to profile settings if needed, 
            // but Profile is on another tab. Just visual here or quick action.
        }
        .padding(.horizontal, 20)
    }
}

struct TaskCardView: View {
    @Bindable var task: IntegratedTask
    
    var body: some View {
        ZStack {
            // Card Background: Clean White/System Background with soft shadow
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
            
            VStack(alignment: .leading, spacing: 16) {
                // Header: Type & Rarity (Replaced Phase)
                HStack {
                    Label(task.type.rawValue, systemImage: iconForType(task.type))
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    // Rarity Badge
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                        Text(task.rarity.rawValue)
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(task.rarity.color.opacity(0.1))
                    .foregroundStyle(task.rarity.color)
                    .clipShape(Capsule())
                }
                
                // Content
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.title)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                        
                        Text(task.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                    
                    // Progress Ring or Status Indicator
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.1), lineWidth: 4)
                            .frame(width: 44, height: 44)
                        
                        Circle()
                            .trim(from: 0, to: task.progress)
                            .stroke(task.phase.color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 44, height: 44)
                        
                        if task.phase == .completed {
                            Image(systemName: "checkmark")
                                .font(.caption.bold())
                                .foregroundStyle(task.phase.color)
                        } else {
                            Text("\(Int(task.progress * 100))%")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                // Footer: Steps Preview
                if !task.steps.isEmpty {
                    HStack {
                        ForEach(task.steps.prefix(3)) { step in
                            Circle()
                                .fill(step.isCompleted ? task.phase.color : Color.gray.opacity(0.2))
                                .frame(width: 6, height: 6)
                        }
                        if task.steps.count > 3 {
                            Circle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(width: 4, height: 4)
                        }
                        Spacer()
                        Text("\(task.steps.filter { $0.isCompleted }.count)/\(task.steps.count) Steps")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(20)
        }
        .contentShape(Rectangle()) // Ensure tap area
    }
    
    private func iconForType(_ type: TaskType) -> String {
        switch type {
        case .reading: return "book.fill"
        case .running: return "figure.run"
        case .creative: return "paintpalette.fill"
        case .music: return "music.note"
        case .general: return "star.fill"
        }
    }
}
