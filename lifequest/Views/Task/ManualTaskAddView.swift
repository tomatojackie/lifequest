//
//  ManualTaskAddView.swift
//  lifequest
//
//  Created for LifeQuest - Manual Task Entry
//

import SwiftUI
import SwiftData

struct ManualTaskAddView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    // Form State
    @State private var title: String = ""
    @State private var description: String = ""
    @State private var selectedCategory: QuestCategory = .introspective
    @State private var selectedDifficulty: TaskDifficulty = .medium
    @State private var durationMinutes: Int = 30
    
    // UI State
    @FocusState private var focusedField: Field?
    
    enum Field {
        case title
        case description
    }
    
    enum TaskDifficulty: String, CaseIterable {
        case easy = "Easy"
        case medium = "Medium"
        case hard = "Hard"
        case epic = "Epic"
        
        var xp: Int {
            switch self {
            case .easy: return 10
            case .medium: return 30
            case .hard: return 50
            case .epic: return 100
            }
        }
        
        var color: Color {
            switch self {
            case .easy: return .green
            case .medium: return .blue
            case .hard: return .purple
            case .epic: return .orange
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                AppTheme.Colors.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Title Input
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Quest Title")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                            
                            TextField("Enter quest title...", text: $title)
                                .font(.title3.weight(.medium))
                                .padding()
                                .background(Color(uiColor: .secondarySystemBackground))
                                .cornerRadius(12)
                                .focused($focusedField, equals: .title)
                                .submitLabel(.next)
                                .onSubmit { focusedField = .description }
                        }
                        
                        // Description Input
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                            
                            TextField("Describe your quest...", text: $description, axis: .vertical)
                                .font(.body)
                                .padding()
                                .background(Color(uiColor: .secondarySystemBackground))
                                .cornerRadius(12)
                                .focused($focusedField, equals: .description)
                                .frame(minHeight: 100, alignment: .top)
                        }
                        
                        // Category Selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Category")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(QuestCategory.allCases, id: \.self) { category in
                                        CategoryPill(
                                            category: category,
                                            isSelected: selectedCategory == category
                                        ) {
                                            withAnimation(.snappy) {
                                                selectedCategory = category
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Difficulty Selection
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Difficulty & Reward")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                Spacer()
                                Text("\(selectedDifficulty.xp) XP")
                                    .font(.headline)
                                    .foregroundStyle(selectedDifficulty.color)
                            }
                            
                            HStack(spacing: 10) {
                                ForEach(TaskDifficulty.allCases, id: \.self) { difficulty in
                                    DifficultyCard(
                                        difficulty: difficulty,
                                        isSelected: selectedDifficulty == difficulty
                                    ) {
                                        withAnimation(.snappy) {
                                            selectedDifficulty = difficulty
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Duration Selection
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Duration")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                Spacer()
                                Text("\(durationMinutes) min")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                            }
                            
                            Slider(value: Binding(
                                get: { Double(durationMinutes) },
                                set: { durationMinutes = Int($0) }
                            ), in: 15...120, step: 15)
                            .tint(AppTheme.Colors.accentPrimary)
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .padding(20)
                }
                
                // Floating Create Button
                VStack {
                    Spacer()
                    Button(action: createQuest) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Create Quest")
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [Color(hex: "8A2BE2"), Color(hex: "4169E1")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                        .shadow(color: .purple.opacity(0.4), radius: 10, x: 0, y: 5)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                    .disabled(title.isEmpty)
                    .opacity(title.isEmpty ? 0.6 : 1.0)
                }
            }
            .navigationTitle("New Quest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func createQuest() {
        let newTask = ActiveTask(
            title: title,
            taskDescription: description.isEmpty ? "No description provided." : description,
            xpReward: selectedDifficulty.xp,
            categoryRaw: selectedCategory.rawValue,
            duration: TimeInterval(durationMinutes * 60)
        )
        
        modelContext.insert(newTask)
        
        // Haptic Feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        dismiss()
    }
}

// MARK: - Components

struct CategoryPill: View {
    let category: QuestCategory
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: category.iconName)
                Text(category.rawValue.capitalized)
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isSelected ? AppTheme.Colors.accentPrimary : Color(uiColor: .secondarySystemBackground))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : Color.primary.opacity(0.1), lineWidth: 1)
            )
        }
    }
}

struct DifficultyCard: View {
    let difficulty: ManualTaskAddView.TaskDifficulty
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(difficulty.rawValue)
                    .font(.caption.weight(.bold))
                Text("\(difficulty.xp)")
                    .font(.title3.weight(.heavy))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? difficulty.color.opacity(0.15) : Color(uiColor: .secondarySystemBackground))
            .foregroundStyle(isSelected ? difficulty.color : .secondary)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(isSelected ? difficulty.color : Color.clear, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

#Preview {
    ManualTaskAddView()
}
