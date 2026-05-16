// MARK: - TarotCardView.swift
import SwiftUI

/// 塔罗牌组件
/// 包含正面（任务信息）和背面（神秘纹理）
/// 支持 3D 翻转动画
struct TarotCardView: View {
    // MARK: - Properties
    
    let task: QuestTemplate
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
            
            // 正面 (Front) - 转换为 TarotTask 用于展示层
            CardFrontView(task: task.asTarotTask, style: style)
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
            // 1. 深邃底色 - 午夜蓝紫渐变
            RoundedRectangle(cornerRadius: 18)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: "1A0F2E"),
                            Color(hex: "2D1B4E"),
                            Color(hex: "1A0F2E")
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            // 2. 装饰性外边框 - 双层烫金
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color(hex: "D4AF37").opacity(0.6), Color(hex: "B8960B").opacity(0.4)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
                .padding(6)
            
            // 3. 内边框
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color(hex: "D4AF37").opacity(0.25), lineWidth: 0.5)
                .padding(14)
            
            // 4. 中心神秘符号 - 月亮与星星
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let centerX = w / 2
                let centerY = h / 2
                let size = min(w, h) * 0.22
                
                ZStack {
                    // 外圈光环
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color(hex: "D4AF37").opacity(0.3), Color(hex: "D4AF37").opacity(0.1)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                        .frame(width: size * 2.8, height: size * 2.8)
                        .position(x: centerX, y: centerY)
                    
                    // 装饰性四角星
                    ForEach(0..<4) { i in
                        let angle = Double(i) * 90.0 * .pi / 180.0
                        let orbitRadius = size * 1.6
                        let starX = centerX + cos(angle) * orbitRadius
                        let starY = centerY + sin(angle) * orbitRadius
                        
                        Image(systemName: "star.fill")
                            .font(.system(size: 8))
                            .foregroundColor(Color(hex: "D4AF37").opacity(0.5))
                            .position(x: starX, y: starY)
                    }
                    
                    // 中心月亮图标
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: size * 0.6, weight: .light))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(hex: "D4AF37"), Color(hex: "F0E68C")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .position(x: centerX, y: centerY)
                        .shadow(color: Color(hex: "D4AF37").opacity(0.4), radius: 8, x: 0, y: 0)
                }
            }
            
            // 5. 四角装饰花纹
            CornerOrnament()
                .rotationEffect(.degrees(0))
            CornerOrnament()
                .rotationEffect(.degrees(90))
            CornerOrnament()
                .rotationEffect(.degrees(180))
            CornerOrnament()
                .rotationEffect(.degrees(270))
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(0.25), radius: 12, x: 0, y: 8)
    }
}

// MARK: - Corner Ornament
private struct CornerOrnament: View {
    var body: some View {
        GeometryReader { geo in
            let size: CGFloat = 24
            Path { path in
                // 绘制L形装饰角
                path.move(to: CGPoint(x: 12, y: 12 + size * 0.6))
                path.addLine(to: CGPoint(x: 12, y: 12))
                path.addLine(to: CGPoint(x: 12 + size * 0.6, y: 12))
            }
            .stroke(Color(hex: "D4AF37").opacity(0.4), lineWidth: 1.5)
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// MARK: - Card Front (Refined)

struct CardFrontView: View {
    let task: TarotTask
    let style: PersonalityStyleAdapter
    
    var body: some View {
        ZStack {
            // 1. 内容背景 (Ultra Thin Material)
            Rectangle()
                .fill(.ultraThinMaterial)
            
            // 2. 边框 (烫金工艺)
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color(hex: "D4AF37").opacity(0.5), lineWidth: 1.5)
            
            // 3. 内容
            VStack(spacing: 0) {
                // 顶部：塔罗符号
                Text(style.toneModifier(for: task.tarotSymbol))
                    .font(.system(size: 12, weight: .medium, design: .serif)) // SF Pro Rounded alternative
                    .foregroundStyle(Color.secondary)
                    .padding(.top, 20)
                    .tracking(2)
                
                Spacer()
                
                // 中心：图标
                Image(systemName: getIconName(for: task))
                    .resizable()
                    .scaledToFit()
                    .frame(height: 60)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "D4AF37"), Color(hex: "E0BFB8")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .padding(.vertical, 20)
                    .shadow(color: Color(hex: "D4AF37").opacity(0.3), radius: 10, x: 0, y: 5)
                
                // 任务标题
                Text(style.toneModifier(for: task.title))
                    .font(.system(.title3, design: .rounded).weight(.medium)) // SF Pro Rounded
                    .foregroundStyle(Color.primary.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                
                // 经验值标签 (Gamified Tag)
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.caption2)
                    Text("\(task.xp) XP")
                        .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color(hex: "98FF98").opacity(0.3)) // Mint Green
                )
                .foregroundStyle(Color(hex: "2E8B57")) // Sea Green text
                .padding(.bottom, 24)
                
                Spacer()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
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
