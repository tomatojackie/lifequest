// MARK: - TarotCardView.swift
import SwiftUI

/// 塔罗牌组件
/// 包含正面（任务信息）和背面（神秘纹理）
/// 支持 3D 翻转动画
struct TarotCardView: View {
    // MARK: - Properties
    
    let task: TarotTask
    var isRevealed: Bool
    var personalityType: PersonalityType = .default // 默认为 Poet
    var namespace: Namespace.ID? // 用于 matchedGeometryEffect
    var matchedGeometryID: String?
    
    // MARK: - Private Properties
    
    private var style: PersonalityStyleAdapter {
        PersonalityStyleAdapter(type: personalityType)
    }
    
    private let cardAspectRatio: CGFloat = 0.6 // 宽/高比例
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            // 背面 (Back)
            CardBackView(style: style)
                .opacity(isRevealed ? 0 : 1)
                .rotation3DEffect(
                    .degrees(isRevealed ? 180 : 0),
                    axis: (x: 0.0, y: 1.0, z: 0.0),
                    perspective: 0.8
                )
            
            // 正面 (Front)
            CardFrontView(task: task, style: style)
                .opacity(isRevealed ? 1 : 0)
                .rotation3DEffect(
                    .degrees(isRevealed ? 0 : -180),
                    axis: (x: 0.0, y: 1.0, z: 0.0),
                    perspective: 0.8
                )
        }
        .aspectRatio(cardAspectRatio, contentMode: .fit)
        .background(Color.clear)
        // 应用 matchedGeometryEffect (如果有)
        .ifLet(namespace, id: matchedGeometryID) { view, ns, id in
            view.matchedGeometryEffect(id: id, in: ns)
        }
        .shadow(color: isRevealed ? style.accentColor.opacity(0.5) : Color.black.opacity(0.3), radius: isRevealed ? 15 : 5, x: 0, y: 5)
        .animation(style.animationStyle, value: isRevealed) // 使用 Personality 动画
    }
}

// MARK: - Card Back

private struct CardBackView: View {
    let style: PersonalityStyleAdapter
    
    var body: some View {
        ZStack {
            // 背景渐变
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(hex: "1A0B2E"), // 深蓝紫
                    style.accentColor.opacity(0.4), // 强调色混合
                    Color(hex: "1A0B2E")
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // 神秘纹理 (使用 Shape 模拟)
            GeometryReader { geo in
                Path { path in
                    let w = geo.size.width
                    let h = geo.size.height
                    
                    // 简单的几何图案
                    path.move(to: CGPoint(x: w * 0.5, y: h * 0.2))
                    path.addLine(to: CGPoint(x: w * 0.8, y: h * 0.5))
                    path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.8))
                    path.addLine(to: CGPoint(x: w * 0.2, y: h * 0.5))
                    path.closeSubpath()
                }
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                
                if style.type == .poet {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        .frame(width: geo.size.width * 0.6)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
            }
            
            // 标志
            VStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 24))
                    .foregroundColor(style.accentColor)
                
                Text("LIFE QUEST")
                    .font(.system(size: 12, weight: .bold, design: style.fontDesign))
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.9))
            }
            
            // 金色边框
            RoundedRectangle(cornerRadius: style.cornerRadius)
                .strokeBorder(
                    LinearGradient(
                        gradient: Gradient(colors: [.yellow.opacity(0.3), style.accentColor.opacity(0.8), .yellow.opacity(0.3)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: style.borderWidth
                )
        }
        .cornerRadius(style.cornerRadius)
    }
}

// MARK: - Card Front

private struct CardFrontView: View {
    let task: TarotTask
    let style: PersonalityStyleAdapter
    
    var body: some View {
        ZStack {
            // 背景
            Color(hex: "F5F0E1") // 羊皮纸色
            
            // 内容
            VStack(spacing: 0) {
                // 顶部：塔罗符号
                Text(style.toneModifier(for: task.tarotSymbol))
                    .font(.system(size: 10, weight: .bold, design: style.fontDesign))
                    .foregroundColor(.gray)
                    .padding(.top, 12)
                
                Spacer()
                
                // 中心：图标或插画 (这里用 SystemImage 模拟)
                Image(systemName: getIconName(for: task))
                    .resizable()
                    .scaledToFit()
                    .frame(height: 60)
                    .foregroundColor(.black.opacity(0.8))
                    .padding(.vertical, 20)
                
                // 任务标题
                Text(style.toneModifier(for: task.title))
                    .font(.system(size: 16, weight: .bold, design: style.fontDesign))
                    .foregroundColor(.black)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // 任务描述
                Text(task.description)
                    .font(.system(size: 10, design: style.fontDesign))
                    .foregroundColor(.black.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .padding(.top, 4)
                    .lineLimit(3)
                
                Spacer()
                
                // 底部信息：XP 和 难度
                HStack {
                    Label("\(task.xp) XP", systemImage: "star.fill")
                        .font(.caption)
                        .foregroundColor(style.accentColor)
                    
                    Spacer()
                    
                    Text(task.difficultyLabel)
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(4)
                }
                .padding(12)
            }
            
            // 装饰边框
            RoundedRectangle(cornerRadius: style.cornerRadius)
                .strokeBorder(Color.black.opacity(0.8), lineWidth: 1)
                .padding(4)
            
            RoundedRectangle(cornerRadius: style.cornerRadius)
                .strokeBorder(Color.black.opacity(0.3), lineWidth: style.borderWidth)
        }
        .cornerRadius(style.cornerRadius)
    }
    
    private func getIconName(for task: TarotTask) -> String {
        // 根据场景或类型返回不同图标
        switch task.sceneType {
        case .outdoor: return "figure.run"
        case .indoor: return "book.fill"
        case .neutral: return "person.2.fill"
        }
    }
}

// MARK: - Helper Extension

extension View {
    /// Helper to conditionally apply modifier with generic parameters
    @ViewBuilder
    func ifLet<Content: View, T, U>(_ param1: T?, id: U?, transform: (Self, T, U) -> Content) -> some View {
        if let p1 = param1, let p2 = id {
            transform(self, p1, p2)
        } else {
            self
        }
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color.gray
        HStack(spacing: 20) {
            TarotCardView(task: TarotTask.mocks[0], isRevealed: false)
                .frame(width: 150)
            
            TarotCardView(task: TarotTask.mocks[0], isRevealed: true)
                .frame(width: 150)
        }
    }
}
