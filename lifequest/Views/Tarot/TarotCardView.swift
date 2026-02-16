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
            CardBackView()
                // 当 isRevealed 为 true (翻开) 时，背面不可见
                .modifier(FlipOpacity(isRevealed: isRevealed, isBack: true))
                .rotation3DEffect(
                    .degrees(isRevealed ? 180 : 0),
                    axis: (x: 0.0, y: 1.0, z: 0.0),
                    perspective: 0.6 // User request: 0.6-0.8
                )
            
            // 正面 (Front)
            CardFrontView(task: task, style: style)
                // 当 isRevealed 为 true (翻开) 时，正面可见
                .modifier(FlipOpacity(isRevealed: isRevealed, isBack: false))
                .rotation3DEffect(
                    .degrees(isRevealed ? 0 : -180),
                    axis: (x: 0.0, y: 1.0, z: 0.0),
                    perspective: 0.6 // User request: 0.6-0.8
                )
        }
        .aspectRatio(cardAspectRatio, contentMode: .fit)
        .background(Color.clear)
        // 应用 matchedGeometryEffect (如果有)
        .ifLet(namespace, id: matchedGeometryID) { view, ns, id in
            view.matchedGeometryEffect(id: id, in: ns)
        }
        // 阴影与材质参数 (User request)
        // 叠加时微错位 2–4px, 轻微旋转 1–3°, 阴影柔和
        // 这里应用基础阴影，具体堆叠逻辑在 DrawView 中处理
        .shadow(
            color: Color.black.opacity(isRevealed ? 0.15 : 0.1),
            radius: isRevealed ? 12 : 4,
            x: 0,
            y: isRevealed ? 6 : 2
        )
    }
}

/// 翻转透明度修改器
/// 确保在旋转到 90 度时切换可见性
private struct FlipOpacity: AnimatableModifier {
    var rotation: Double
    var isBack: Bool
    
    init(isRevealed: Bool, isBack: Bool) {
        self.isBack = isBack
        // 映射 boolean 到 rotation 值 (0...180)
        self.rotation = isRevealed ? 180 : 0
    }
    
    var animatableData: Double {
        get { rotation }
        set { rotation = newValue }
    }
    
    func body(content: Content) -> some View {
        content
            .opacity(isHidden ? 0 : 1)
            // 避免触摸穿透
            .allowsHitTesting(!isHidden)
    }
    
    private var isHidden: Bool {
        if isBack {
            return rotation > 90
        } else {
            return rotation <= 90
        }
    }
}

// MARK: - Card Back (New Design)

struct CardBackView: View {
    var body: some View {
        ZStack {
            // 1. 实体卡牌背景 (无透明)
            // 紫色低饱和渐变
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(hex: "5D5C76"), // Muted Purple Gray
                    Color(hex: "3F3D56")  // Darker Muted Purple
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // 2. 几何神秘图形 (圆形 + 三角结构)
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                
                ZStack {
                    // 圆形
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        .frame(width: w * 0.7)
                    
                    // 三角形
                    Path { path in
                        path.move(to: CGPoint(x: w * 0.5, y: h * 0.25))
                        path.addLine(to: CGPoint(x: w * 0.8, y: h * 0.75))
                        path.addLine(to: CGPoint(x: w * 0.2, y: h * 0.75))
                        path.closeSubpath()
                    }
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    
                    // 倒三角 (形成六芒星暗示)
                    Path { path in
                        path.move(to: CGPoint(x: w * 0.5, y: h * 0.75))
                        path.addLine(to: CGPoint(x: w * 0.8, y: h * 0.25))
                        path.addLine(to: CGPoint(x: w * 0.2, y: h * 0.25))
                        path.closeSubpath()
                    }
                    .stroke(Color.white.opacity(0.05), lineWidth: 1)
                }
                .position(x: w/2, y: h/2)
            }
            
            // 3. 极细描边
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.5)
            
            // 4. 轻微内阴影 (使用 Overlay 模拟)
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.black.opacity(0.2), lineWidth: 2)
                .blur(radius: 2)
                .mask(
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Color.black, lineWidth: 2)
                )
                .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .cornerRadius(18) // 圆角 16–20
        // 保持厚度感 (外阴影在 CardView 层添加)
    }
}

// MARK: - Card Front (Refined)

struct CardFrontView: View {
    let task: TarotTask
    let style: PersonalityStyleAdapter
    
    var body: some View {
        ZStack {
            // 背景 - 实体纸张质感 (Warm Off-White)
            Color(hex: "F9F7F2")
            
            // 纹理 (Optional noise can be added here, but keep it minimal)
            
            // 内容
            VStack(spacing: 0) {
                // 顶部：塔罗符号
                Text(style.toneModifier(for: task.tarotSymbol))
                    .font(.system(size: 10, weight: .medium, design: .serif))
                    .foregroundColor(Color(hex: "8E8E93"))
                    .padding(.top, 16)
                    .tracking(1)
                
                Spacer()
                
                // 中心：图标
                Image(systemName: getIconName(for: task))
                    .resizable()
                    .scaledToFit()
                    .frame(height: 50)
                    .foregroundColor(Color(hex: "3F3D56")) // Match back theme
                    .padding(.vertical, 20)
                    .opacity(0.8)
                
                // 任务标题
                Text(style.toneModifier(for: task.title))
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .foregroundColor(Color(hex: "1C1C1E"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .lineLimit(2)
                
                // 任务描述
                Text(task.description)
                    .font(.system(size: 10, design: .serif))
                    .foregroundColor(Color(hex: "636366"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .lineLimit(3)
                    .lineSpacing(2)
                
                Spacer()
                
                // 底部信息：XP
                HStack {
                    Text("\(task.xp) XP")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(Color(hex: "8E8E93"))
                    
                    Spacer()
                    
                    // 难度点
                    HStack(spacing: 2) {
                        ForEach(0..<3) { i in
                            Circle()
                                .fill(i < difficultyLevel(task.difficultyLabel) ? Color(hex: "3F3D56") : Color.gray.opacity(0.2))
                                .frame(width: 4, height: 4)
                        }
                    }
                }
                .padding(16)
            }
            
            // 极细描边
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.black.opacity(0.05), lineWidth: 0.5)
        }
        .cornerRadius(18)
    }
    
    private func difficultyLevel(_ label: String) -> Int {
        switch label {
        case "Common": return 1
        case "Rare": return 2
        case "Epic": return 3
        default: return 1
        }
    }
}

// Helper to avoid build errors if not defined elsewhere
private func getIconName(for task: TarotTask) -> String {
    if task.title.contains("Run") { return "figure.run" }
    if task.title.contains("Read") { return "book.fill" }
    if task.title.contains("Music") { return "music.note" }
    return "star.fill"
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
