// MARK: - TitleUnlockOverlay.swift
import SwiftUI

struct TitleUnlockOverlay: View {
    let title: PlayerTitle
    let onDismiss: () -> Void
    
    @State private var isVisible = false
    @State private var scale: CGFloat = 0.5
    
    var body: some View {
        ZStack {
            // 背景虚化
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .opacity(isVisible ? 1 : 0)
            
            // 卡片内容
            VStack(spacing: 20) {
                Text("NEW TITLE UNLOCKED!")
                    .font(.system(size: 14, weight: .black, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.8))
                    .tracking(2)
                
                // 称号展示
                Text(title.name)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(rarityColor(for: title.rarity))
                            .shadow(color: rarityColor(for: title.rarity).opacity(0.6), radius: 15)
                    )
                    .scaleEffect(isVisible ? 1.1 : 1.0)
                    .animation(
                        .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                        value: isVisible
                    )
                
                Text(title.rarity.rawValue.uppercased())
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(rarityColor(for: title.rarity).opacity(0.8))
                    .tracking(1)
            }
            .padding(40)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(hex: "1A1A2E"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(
                                LinearGradient(
                                    colors: [rarityColor(for: title.rarity), .clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 2
                            )
                    )
                    .shadow(color: .black.opacity(0.5), radius: 20, x: 0, y: 10)
            )
            .scaleEffect(scale)
            .opacity(isVisible ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                isVisible = true
                scale = 1.0
            }
            
            // 2秒后自动消失
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.3)) {
                    isVisible = false
                    scale = 0.8
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onDismiss()
                }
            }
        }
    }
    
    // 稀有度颜色映射 (复用逻辑)
    private func rarityColor(for rarity: PlayerTitle.TitleRarity) -> Color {
        switch rarity {
        case .common: return .gray
        case .rare: return .blue
        case .epic: return .purple
        case .legendary: return .yellow
        }
    }
}
