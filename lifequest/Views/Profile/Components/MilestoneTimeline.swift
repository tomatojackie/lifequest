// MARK: - MilestoneTimeline.swift
import SwiftUI

struct MilestoneTimeline: View {
    let milestones: [MilestoneRecord]
    
    var sortedMilestones: [MilestoneRecord] {
        milestones.sorted { $0.timestamp > $1.timestamp }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("里程碑")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
                .padding(.bottom, 12)
            
            if sortedMilestones.isEmpty {
                ContentUnavailableView("暂无里程碑", systemImage: "flag.slash")
            } else {
                ForEach(Array(sortedMilestones.enumerated()), id: \.element.id) { index, milestone in
                    HStack(alignment: .top, spacing: 16) {
                        // 时间轴图标
                        ZStack {
                            Circle()
                                .fill(Color(uiColor: .systemBackground))
                                .frame(width: 32, height: 32)
                                .shadow(color: .black.opacity(0.1), radius: 2)
                            
                            Image(systemName: milestone.iconName ?? "star.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(.blue)
                        }
                        .overlay(
                            // 连接线
                            Group {
                                if index < sortedMilestones.count - 1 {
                                    Rectangle()
                                        .fill(Color.gray.opacity(0.2))
                                        .frame(width: 2)
                                        .offset(y: 20)
                                }
                            },
                            alignment: .bottom
                        )
                        .zIndex(1)
                        
                        // 内容
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(milestone.title)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                
                                Spacer()
                                
                                Text(milestone.timestamp.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Text(milestone.milestoneDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 4)
                        .padding(.bottom, 20)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}
