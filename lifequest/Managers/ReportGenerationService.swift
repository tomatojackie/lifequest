import Foundation
import SwiftUI

// MARK: - Report Generation Service
// This service simulates a local Large Language Model (LLM) generation process.
// In a production environment with a real local model (e.g., Llama 3 8B via CoreML or MLX),
// this service would load the model weights and perform inference locally.
// For this implementation, we use a sophisticated rule-based engine to generate
// high-quality, persona-driven reports that mimic LLM output.

class ReportGenerationService {
    
    static let shared = ReportGenerationService()
    
    enum ReportType {
        case daily
        case weekly
    }
    
    struct GenerationResult {
        let content: String
        let moodImageName: String
        let title: String
        let tags: [String]
    }
    
    // Simulate async generation delay
    func generateReport(
        type: ReportType,
        userProgress: UserProgress,
        completion: @escaping (GenerationResult) -> Void
    ) {
        // Simulate processing time (1.5 - 3.0 seconds) to mimic local inference
        let delay = Double.random(in: 1.5...3.0)
        
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + delay) {
            let result = self.performLocalInference(type: type, progress: userProgress)
            
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }
    
    private func performLocalInference(type: ReportType, progress: UserProgress) -> GenerationResult {
        let style = progress.userStyle
        let tasks = getRelevantTasks(type: type, progress: progress)
        let location = progress.currentCity ?? "Unknown City"
        // Use current context for general report atmosphere if needed, 
        // but individual task contexts will be prioritized in the report body.
        let weather = "Sunny" 
        
        // 1. Construct the "Prompt" context
        // In a real LLM integration, this prompt would be fed to the model.
        let _ = """
        Role: \(style)
        Task: Generate a \(type == .daily ? "daily" : "weekly") report.
        Context: Location: \(location), Weather: \(weather).
        Completed Tasks: \(tasks.map { $0.title }.joined(separator: ", "))
        Requirement: Use emojis, be visual, match the persona tone.
        """
        
        // 2. Generate Content based on Persona Rules (Simulating LLM Output)
        let content = generateContent(style: style, type: type, tasks: tasks, location: location, weather: weather)
        let title = generateTitle(style: style, type: type)
        let moodImage = selectMoodImage(style: style, type: type)
        let tags = generateTags(style: style, tasks: tasks)
        
        return GenerationResult(
            content: content,
            moodImageName: moodImage,
            title: title,
            tags: tags
        )
    }
    
    private func getRelevantTasks(type: ReportType, progress: UserProgress) -> [ActiveTask] {
        let calendar = Calendar.current
        let now = Date()
        
        return progress.activeTasks.filter { task in
            guard task.isCompleted, let date = task.completedAt else { return false }
            
            if type == .daily {
                return calendar.isDateInToday(date)
            } else {
                // Weekly: last 7 days
                let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: now)!
                return date >= sevenDaysAgo
            }
        }
    }
    
    // MARK: - Persona Engines
    
    private func generateContent(style: String, type: ReportType, tasks: [ActiveTask], location: String, weather: String) -> String {
        let taskCount = tasks.count
        let totalXP = tasks.reduce(0) { $0 + $1.xpReward }
        
        if style == "铁血教练" || style == "铁血教官" {
            // Coach Persona: Direct, motivating, military style
            if taskCount == 0 {
                return """
                🛑 **REPORT STATUS: EMPTY**
                
                Soldier, listen up! Today was a blank slate. That's unacceptable for a warrior.
                
                📍 HQ Location: \(location)
                
                Zero tasks completed means zero progress. The enemy (laziness) is winning.
                
                **Mission for tomorrow:**
                1. Wake up.
                2. Conquer at least one objective.
                3. Don't make excuses.
                
                Dismissed! 👊
                """
            } else {
                let taskList = tasks.map { task -> String in
                    var entry = "✅ \(task.title) (+\(task.xpReward) XP)"
                    if let loc = task.completedLocation, let cond = task.completedWeather {
                        entry += "\n   └─ 📍 \(loc) | 🌡 \(cond)"
                    }
                    return entry
                }.joined(separator: "\n")
                
                return """
                🔥 **MISSION DEBRIEF**
                
                Good work, soldier! You crushed \(taskCount) objectives today.
                
                📍 Current Sector: \(location)
                
                **Victories Secured:**
                \(taskList)
                
                **Total XP Gained:** \(totalXP)
                
                You're stronger than you were yesterday. But don't get comfortable. The battlefield changes every day. Rest up, refuel, and prepare for tomorrow's assault.
                
                Stay hard. 🏋️‍♂️💪
                """
            }
        } else {
            // Poet Persona: Romantic, reflective, metaphorical
            if taskCount == 0 {
                return """
                🍃 **The Blank Page**
                
                The day passed quietly in \(location).
                
                Sometimes, doing nothing is also a form of being. The wind blows, the leaves fall, and we simply exist.
                
                Today, no quests were marked done, but perhaps the soul found its own rest.
                
                "Rest is not idleness, and to lie sometimes on the grass under trees on a summer's day... is by no means a waste of time."
                
                Await the morrow's inspiration. 🌙✨
                """
            } else {
                let taskList = tasks.map { task -> String in
                    var entry = "✨ \(task.title)"
                    if let loc = task.completedLocation, let cond = task.completedWeather {
                        entry += "\n   ~ A moment seized in \(loc) under \(cond) skies."
                    }
                    return entry
                }.joined(separator: "\n\n")
                
                return """
                📜 **Chronicles of the Day**
                
                In the embrace of \(location), stories were written...
                
                Today, you wove \(taskCount) new threads into the tapestry of life.
                
                **Moments Captured:**
                \(taskList)
                
                You gathered \(totalXP) fragments of light (XP).
                
                Each completed task is a stanza in your poem. As the sun sets, reflect on these small victories. They are the fireflies in the dark forest of existence.
                
                Sleep well, traveler. 🕯️📖
                """
            }
        }
    }
    
    private func generateTitle(style: String, type: ReportType) -> String {
        let period = type == .daily ? "Daily" : "Weekly"
        if style == "铁血教练" || style == "铁血教官" {
            return "\(period) Tactical Assessment"
        } else {
            return "\(period) Soul Reflection"
        }
    }
    
    private func selectMoodImage(style: String, type: ReportType) -> String {
        if style == "铁血教练" || style == "铁血教官" {
            return "figure.strengthtraining.traditional"
        } else {
            return "feather.fill"
        }
    }
    
    private func generateTags(style: String, tasks: [ActiveTask]) -> [String] {
        if style == "铁血教练" || style == "铁血教官" {
            return ["#Discipline", "#NoPainNoGain", "#Victory"]
        } else {
            return ["#Mindfulness", "#Journey", "#Serenity"]
        }
    }
}
