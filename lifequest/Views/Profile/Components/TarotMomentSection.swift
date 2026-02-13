// MARK: - TarotMomentSection.swift
import SwiftUI

struct TarotMomentSection: View {
    let milestones: [MilestoneRecord]
    
    // 筛选 category == "tarotMoment"
    var tarotMoments: [MilestoneRecord] {
        milestones
            .filter { $0.category == "tarotMoment" }
            .sorted { $0.timestamp > $1.timestamp }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("命运时刻")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            
            if tarotMoments.isEmpty {
                // 占位
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.largeTitle)
                            .foregroundStyle(.gray.opacity(0.3))
                        Text("等待命运的启示...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.vertical, 20)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(tarotMoments) { moment in
                            TarotMomentCard(moment: moment)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}

struct TarotMomentCard: View {
    let moment: MilestoneRecord
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "suit.spade.fill") // 这里的图标应该根据内容变化
                    .font(.caption)
                    .foregroundStyle(.purple)
                
                Text(moment.timestamp.formatted(date: .numeric, time: .omitted))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            Text(moment.title)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Text(moment.milestoneDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding()
        .frame(width: 160)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.purple.opacity(0.2), lineWidth: 1)
        )
    }
}
