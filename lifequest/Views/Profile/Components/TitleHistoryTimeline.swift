// MARK: - TitleHistoryTimeline.swift
import SwiftUI

struct TitleHistoryTimeline: View {
    let historyRecords: [TitleHistoryRecord]
    let activeTitleID: UUID?
    
    // 按时间倒序排序
    var sortedRecords: [TitleHistoryRecord] {
        historyRecords.sorted { $0.unlockedAt > $1.unlockedAt }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("称号履历")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
                .padding(.bottom, 12)
            
            if sortedRecords.isEmpty {
                ContentUnavailableView("暂无称号记录", systemImage: "trophy.slash")
            } else {
                ForEach(Array(sortedRecords.enumerated()), id: \.element.id) { index, record in
                    HStack(alignment: .top, spacing: 16) {
                        // 时间轴线
                        VStack(spacing: 0) {
                            Circle()
                                .fill(rarityColor(record.rarityRaw))
                                .frame(width: 12, height: 12)
                                .background(
                                    Circle()
                                        .stroke(Color.white, lineWidth: 2)
                                )
                            
                            if index < sortedRecords.count - 1 {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 2)
                                    .frame(maxHeight: .infinity)
                            }
                        }
                        .frame(width: 20)
                        
                        // 内容卡片
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(record.titleName)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                
                                Spacer()
                                
                                // 当前佩戴标记
                                // 这里简化判断：如果 record.titleName == activeTitleName，或者通过 ID 关联
                                // 由于 TitleHistoryRecord 没有直接关联 activeTitleID，我们通过名称匹配或外部传入
                                // 这里假设 activeTitleID 无法直接匹配（因为是不同模型），用名称匹配
                                if activeTitleID != nil {
                                    // 这是一个简化的逻辑，实际上应该检查是否是 ActiveTitle
                                    // 这里暂时只显示时间
                                    Text(record.unlockedAt.formatted(date: .numeric, time: .omitted))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            HStack {
                                Text(record.rarityRaw.capitalized)
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(rarityColor(record.rarityRaw).opacity(0.1))
                                    .foregroundStyle(rarityColor(record.rarityRaw))
                                    .clipShape(Capsule())
                                
                                Spacer()
                            }
                        }
                        .padding(.bottom, 24)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
    
    private func rarityColor(_ rarity: String) -> Color {
        switch rarity {
        case "common": return .gray
        case "rare": return .blue
        case "epic": return .purple
        case "legendary": return .yellow
        default: return .gray
        }
    }
}
