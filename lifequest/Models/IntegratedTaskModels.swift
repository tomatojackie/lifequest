// MARK: - IntegratedTaskModels.swift
import SwiftUI
import SwiftData
import Observation

// MARK: - 1. Integrated Task (Core Model)

enum TaskPhase: String, CaseIterable, Codable {
    case preparation = "Preparation"
    case execution = "Execution"
    case recording = "Recording"
    case completed = "Completed"
    
    var color: Color {
        switch self {
        case .preparation: return .blue
        case .execution: return .orange
        case .recording: return .purple
        case .completed: return .green
        }
    }
}

enum TaskType: String, Codable {
    case general = "General"
    case reading = "Reading"
    case running = "Running"
    case creative = "Creative"
    case music = "Music"
}

enum TaskRarity: String, Codable {
    case common = "Common"
    case rare = "Rare"
    case epic = "Epic"
    case legendary = "Legendary"
    
    var color: Color {
        switch self {
        case .common: return .gray
        case .rare: return .blue
        case .epic: return .purple
        case .legendary: return .orange
        }
    }
}

struct TaskStep: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool
}

@Observable
class IntegratedTask: Identifiable {
    let id: UUID
    var title: String
    var summary: String
    var type: TaskType
    var phase: TaskPhase
    var progress: Double // 0.0 to 1.0
    var xpReward: Int
    var rarity: TaskRarity
    var steps: [TaskStep]
    var recordingText: String // User input for "Recording" phase
    var recordingPhotos: [Data] = []  // 存储任务完成时的照片
    var executionPhotos: [Data] = []  // 存储任务执行过程中的照片
    var recordingAudioData: Data?     // 存储录音音频数据
    
    // Contextual Metadata (Protocol-based in concept, but using enum/struct for simplicity here)
    var metadata: TaskMetadata?
    
    // Persistence Link
    var sourceTaskID: UUID?
    
    // Timer Persistence
    var startedAt: Date?
    var firstStartedAt: Date?
    var completedAt: Date?
    var duration: TimeInterval
    var accumulatedTime: TimeInterval
    
    init(
        id: UUID = UUID(),
        title: String,
        summary: String,
        type: TaskType = .general,
        phase: TaskPhase = .preparation,
        progress: Double = 0.0,
        xpReward: Int = 10,
        rarity: TaskRarity = .common,
        steps: [TaskStep] = [],
        recordingText: String = "",
        recordingAudioData: Data? = nil,
        metadata: TaskMetadata? = nil,
        sourceTaskID: UUID? = nil,
        startedAt: Date? = nil,
        firstStartedAt: Date? = nil,
        completedAt: Date? = nil,
        duration: TimeInterval = 45 * 60,
        accumulatedTime: TimeInterval = 0
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.type = type
        self.phase = phase
        self.progress = progress
        self.xpReward = xpReward
        self.rarity = rarity
        self.steps = steps
        self.recordingText = recordingText
        self.recordingAudioData = recordingAudioData
        self.metadata = metadata
        self.sourceTaskID = sourceTaskID
        self.startedAt = startedAt
        self.firstStartedAt = firstStartedAt
        self.completedAt = completedAt
        self.duration = duration
        self.accumulatedTime = accumulatedTime
    }
}

// MARK: - 2. Metadata Definitions

enum TaskMetadata {
    case book(BookEntity)
    case health(HealthMetricEntity)
    case general
}

struct BookEntity: Codable {
    var title: String
    var author: String
    var coverImageName: String
    var currentPage: Int
    var totalPages: Int
    
    var progress: Double {
        return Double(currentPage) / Double(totalPages)
    }
}

struct HealthMetricEntity: Codable {
    var distanceKM: Double
    var durationMinutes: Double
    var heartRateZone: String // e.g., "Zone 2"
    var pace: String // e.g., "5'30\""
    var routeImageName: String
}

// MARK: - 3. Mock Data Factory

class TaskFactory {
    static func createMockTasks() -> [IntegratedTask] {
        return [
            IntegratedTask(
                title: "Deep Reading: The Three-Body Problem",
                summary: "Immerse yourself in the cosmic sociology of the Dark Forest.",
                type: .reading,
                phase: .execution,
                progress: 0.45,
                xpReward: 150,
                rarity: .epic,
                steps: [
                    TaskStep(title: "Read Chapter 5", isCompleted: true),
                    TaskStep(title: "Highlight key concepts", isCompleted: false),
                    TaskStep(title: "Log reading progress", isCompleted: false)
                ],
                metadata: .book(BookEntity(
                    title: "The Three-Body Problem",
                    author: "Cixin Liu",
                    coverImageName: "book.cover",
                    currentPage: 120,
                    totalPages: 302
                )),
                duration: 60 * 60
            ),
            IntegratedTask(
                title: "Zone 2 Recovery Run",
                summary: "Build aerobic base with low-intensity steady state cardio.",
                type: .running,
                phase: .preparation,
                progress: 0.0,
                xpReward: 100,
                rarity: .rare,
                steps: [
                    TaskStep(title: "Warm up for 5 mins", isCompleted: false),
                    TaskStep(title: "Run 5km in Zone 2", isCompleted: false),
                    TaskStep(title: "Cool down stretch", isCompleted: false)
                ],
                metadata: .health(HealthMetricEntity(
                    distanceKM: 5.0,
                    durationMinutes: 45,
                    heartRateZone: "Zone 2",
                    pace: "6'00\"",
                    routeImageName: "map.route"
                )),
                duration: 45 * 60
            )
        ]
    }
    
    // Adapter to convert SwiftData ActiveTask to IntegratedTask
    static func from(activeTask: ActiveTask) -> IntegratedTask {
        // Simple heuristic mapping
        let type: TaskType
        var steps: [TaskStep] = []
        
        if activeTask.title.contains("Read") || activeTask.title.contains("Book") {
            type = .reading
            steps = [
                TaskStep(title: "Choose a quiet spot", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Set phone to DND", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Prepare a drink", isCompleted: activeTask.isCompleted)
            ]
        } else if activeTask.title.contains("Run") || activeTask.title.contains("Walk") {
            type = .running
            steps = [
                TaskStep(title: "Warm up properly", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Check weather", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Hydrate before start", isCompleted: activeTask.isCompleted)
            ]
        } else if activeTask.title.contains("Music") || activeTask.title.contains("Listen") {
            type = .music
            steps = [
                TaskStep(title: "Use good headphones", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Close your eyes", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Focus on instruments", isCompleted: activeTask.isCompleted)
            ]
        } else {
            type = .general
            steps = [
                TaskStep(title: "Define clear goal", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Remove distractions", isCompleted: activeTask.isCompleted),
                TaskStep(title: "Start with small step", isCompleted: activeTask.isCompleted)
            ]
        }
        
        // Determine Rarity based on XP
        let rarity: TaskRarity
        switch activeTask.xpReward {
        case 0..<50: rarity = .common
        case 50..<100: rarity = .rare
        case 100..<200: rarity = .epic
        default: rarity = .legendary
        }
        
        return IntegratedTask(
            id: activeTask.id,
            title: activeTask.title,
            summary: activeTask.taskDescription,
            type: type,
            phase: activeTask.isCompleted ? .completed : (activeTask.firstStartedAt != nil ? .execution : .preparation),
            progress: activeTask.isCompleted ? 1.0 : 0.0,
            xpReward: activeTask.xpReward,
            rarity: rarity,
            steps: steps,
            recordingText: activeTask.recordingText ?? "",
            recordingAudioData: activeTask.recordingAudioData,
            sourceTaskID: activeTask.id,
            startedAt: activeTask.startedAt,
            firstStartedAt: activeTask.firstStartedAt,
            completedAt: activeTask.completedAt,
            duration: activeTask.duration,
            accumulatedTime: activeTask.accumulatedTime
        )
    }
}
