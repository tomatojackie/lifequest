// MARK: - PersonalityCardView.swift
import SwiftUI

/// 性格选择卡片组件
struct PersonalityCardView: View {
    // MARK: - Properties
    
    let title: String
    let subtitle: String
    let description: String
    let colorTheme: Color
    let iconName: String
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void
    
    // MARK: - Body
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // 背景容器
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [
                                colorTheme.opacity(isSelected ? 0.3 : 0.1),
                                Color.black.opacity(0.5)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                isSelected ? colorTheme : colorTheme.opacity(0.3),
                                lineWidth: isSelected ? 2 : 1
                            )
                    )
                    .shadow(
                        color: isSelected ? colorTheme.opacity(0.5) : .clear,
                        radius: 20,
                        x: 0,
                        y: 0
                    )
                
                VStack(spacing: 20) {
                    // 图标
                    ZStack {
                        Circle()
                            .fill(colorTheme.opacity(0.2))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: iconName)
                            .font(.system(size: 40))
                            .foregroundStyle(colorTheme)
                    }
                    .padding(.top, 30)
                    
                    VStack(spacing: 8) {
                        Text(subtitle)
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundStyle(colorTheme.opacity(0.8))
                            .tracking(2)
                        
                        Text(title)
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    
                    // 分隔线
                    Rectangle()
                        .fill(colorTheme.opacity(0.3))
                        .frame(height: 1)
                        .padding(.horizontal, 40)
                    
                    Text(description)
                        .font(.system(size: 14))
                        .foregroundStyle(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                    
                    Spacer()
                    
                    // 选中状态指示
                    if isSelected {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("SELECTED")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(colorTheme)
                        .padding(.bottom, 30)
                        .transition(.scale.combined(with: .opacity))
                    } else {
                        Spacer().frame(height: 44) // 占位
                    }
                }
            }
            // 匹配几何效果 (用于转场动画)
            // .matchedGeometryEffect(id: "card_\(subtitle)", in: namespace)
        }
        .buttonStyle(ScaleButtonStyle())
        .frame(maxWidth: .infinity, maxHeight: 450)
    }
}

// MARK: - Helper

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.3), value: configuration.isPressed)
    }
}

struct PersonalityCardPreviewWrapper: View {
    @Namespace var ns
    
    var body: some View {
        HStack {
            PersonalityCardView(
                title: "铁血教官",
                subtitle: "COACH",
                description: "纪律 · 行动 · 征服",
                colorTheme: .red,
                iconName: "flame.fill",
                isSelected: true,
                namespace: ns,
                action: {}
            )
            
            PersonalityCardView(
                title: "避世诗人",
                subtitle: "POET",
                description: "浪漫 · 灵感 · 自由",
                colorTheme: .purple,
                iconName: "wind",
                isSelected: false,
                namespace: ns,
                action: {}
            )
        }
        .padding()
        .background(Color.black)
    }
}

#Preview {
    PersonalityCardPreviewWrapper()
}
