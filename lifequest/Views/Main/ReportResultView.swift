import SwiftUI

struct ReportResultView: View {
    let reportType: ReportGenerationService.ReportType
    let userProgress: UserProgress
    @Environment(\.dismiss) private var dismiss
    
    @State private var isGenerating = true
    @State private var result: ReportGenerationService.GenerationResult?
    @State private var typedContent: String = ""
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if isGenerating {
                        VStack(spacing: 20) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .padding(.top, 60)
                            
                            Text("Connecting to Local AI Core...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            
                            Text("Analyzing Context: \(userProgress.currentCity ?? "Unknown Location")...")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 300)
                    } else if let result = result {
                        // Header
                        VStack(spacing: 12) {
                            Image(systemName: result.moodImageName)
                                .font(.system(size: 48))
                                .foregroundStyle(Color.accentColor)
                                .padding()
                                .background(
                                    Circle()
                                        .fill(Color.accentColor.opacity(0.1))
                                )
                            
                            Text(result.title)
                                .font(.title)
                                .fontWeight(.bold)
                                .multilineTextAlignment(.center)
                            
                            HStack {
                                ForEach(result.tags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.gray.opacity(0.1))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.top, 20)
                        
                        // Content Card
                        VStack(alignment: .leading, spacing: 16) {
                            Text(result.content) // SwiftUI supports Markdown automatically
                                .font(.body)
                                .lineSpacing(6)
                                .foregroundStyle(Color.primary)
                                .padding()
                        }
                        .frame(maxWidth: .infinity)
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
                        
                        // Actions
                        HStack(spacing: 16) {
                            Button(action: {
                                // Share action placeholder
                            }) {
                                Label("Share", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            
                            Button(action: {
                                dismiss()
                            }) {
                                Text("Done")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .foregroundStyle(.primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding(.top, 20)
                    }
                }
                .padding(24)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !isGenerating {
                        Button("Close") {
                            dismiss()
                        }
                    }
                }
            }
        }
        .onAppear {
            startGeneration()
        }
    }
    
    private func startGeneration() {
        ReportGenerationService.shared.generateReport(type: reportType, userProgress: userProgress) { result in
            withAnimation {
                self.result = result
                self.isGenerating = false
            }
        }
    }
}
