// MARK: - IdentityHeaderView.swift
import SwiftUI

struct IdentityHeaderView: View {
    let userProgress: UserProgress
    
    // 使用 XPLevelEngine 计算进度
    private let engine = XPLevelEngine()
    
    var body: some View {
        ZStack {
            // 背景渐变
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "2C3E50"), Color(hex: "4CA1AF")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
            
            // 装饰纹理
            RoundedRectangle(cornerRadius: 20)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.2), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            
            VStack(spacing: 16) {
                HStack(alignment: .top) {
                    // 头像区域 (简化为等级圆环)
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.2), lineWidth: 4)
                            .frame(width: 60, height: 60)
                        
                        Text("\(userProgress.currentLevel)")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        // 称号显示
                        if let title = userProgress.activeTitle {
                            Text(title.name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(rarityColor(for: title.rarity))
                                        .shadow(color: rarityColor(for: title.rarity).opacity(0.5), radius: 5)
                                )
                        } else {
                            Text("暂无称号")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        
                        Text("冒险者 ID: \(String(userProgress.id.uuidString.prefix(8)))")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    
                    Spacer()
                }
                
                // XP 进度条
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        let currentLevelXP = engine.requiredXP(for: userProgress.currentLevel)
                        let nextLevelXP = engine.requiredXP(for: userProgress.currentLevel + 1)
                        let currentXP = userProgress.totalXP
                        
                        let range = Double(nextLevelXP - currentLevelXP)
                        let completed = Double(currentXP - currentLevelXP)
                        let percent = range > 0 ? max(0, min(completed / range, 1.0)) : 1.0
                        
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.black.opacity(0.3))
                                .frame(height: 8)
                            
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.cyan, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * percent, height: 8)
                        }
                    }
                    .frame(height: 8)
                    
                    HStack {
                        Text("XP \(userProgress.totalXP)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.8))
                        
                        Spacer()
                        
                        let remaining = engine.remainingXP(currentXP: userProgress.totalXP, level: userProgress.currentLevel)
                        Text("NEXT LV -\(remaining)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
            }
            .padding(20)
        }
        .padding(.horizontal)
        .frame(height: 160)
    }
    
    // 稀有度颜色映射
    private func rarityColor(for rarity: PlayerTitle.TitleRarity) -> Color {
        switch rarity {
        case .common: return .gray
        case .rare: return .blue
        case .epic: return .purple
        case .legendary: return .yellow // gold 近似色
        }
    }
}
