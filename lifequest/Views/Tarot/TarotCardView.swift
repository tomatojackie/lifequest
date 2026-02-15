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
                // 当 isRevealed 为 true (翻开) 时，背面不可见
                // 使用 opacity 确保在 90 度切换，但这里使用 standard rotation trick
                // Back starts at 0. When revealed (flip), it goes to 180.
                .modifier(FlipOpacity(isRevealed: isRevealed, isBack: true))
                .rotation3DEffect(
                    .degrees(isRevealed ? 180 : 0),
                    axis: (x: 0.0, y: 1.0, z: 0.0),
                    perspective: 0.8
                )
            
            // 正面 (Front)
            CardFrontView(task: task, style: style)
                // 当 isRevealed 为 true (翻开) 时，正面可见
                // Front starts at -180. When revealed (flip), it goes to 0.
                .modifier(FlipOpacity(isRevealed: isRevealed, isBack: false))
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
        .shadow(color: isRevealed ? style.accentColor.opacity(0.3) : Color.black.opacity(0.2), radius: isRevealed ? 20 : 5, x: 0, y: 10)
        // 移除内部 animation，由外部控制以确保同步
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
            // 背面：0~90度可见，90~180度隐藏
            return rotation > 90
        } else {
            // 正面：0~90度隐藏，90~180度可见 (注意 Front 是从 -180 到 0，但这里逻辑被简化为 0-180 进度)
            // 实际上 Front 旋转是从 -180 -> 0。
            // 当 isRevealed = true, Front = 0.
            // 当 isRevealed = false, Front = -180.
            // 我们的 animatableData 'rotation' 只是一个 0->180 的代理进度值。
            // 当进度 > 90 (即接近翻开状态)，Front 应该可见。
            return rotation <= 90
        }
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
}

// Helper to avoid build errors if not defined elsewhere
private func getIconName(for task: TarotTask) -> String {
    // Simple mapping based on title or type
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
