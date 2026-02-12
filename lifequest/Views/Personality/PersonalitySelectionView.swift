// MARK: - PersonalitySelectionView.swift
import SwiftUI
import SwiftData

/// 性格选择页面
/// 展示“铁血教官”与“避世诗人”供用户选择
struct PersonalitySelectionView: View {
    @State private var viewModel = PersonalitySelectionViewModel()
    @Environment(\.modelContext) private var modelContext
    @Namespace private var animationNamespace
    
    // 查询当前用户（假设只有一个活跃用户，或者通过登录状态传递）
    // 这里简化处理：直接查询所有用户，取第一个（实际应由上层传入 ID）
    // 为了更严谨，我们在 LoginViewModel 中已经处理了 ID，这里我们假设 LoginView 传递了 context 或者我们通过 Query 获取当前 session 用户
    // 由于 SwiftData @Query 是动态的，我们这里简单查出最近登录的一个用户
    @Query(sort: \UserProfile.createdAt, order: .reverse) private var users: [UserProfile]
    
    var body: some View {
        ZStack {
            // 背景
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 30) {
                // 标题区
                VStack(spacing: 10) {
                    Text("CHOOSE YOUR PATH")
                        .font(.system(size: 28, weight: .black, design: .monospaced))
                        .foregroundStyle(.white)
                        .tracking(2)
                    
                    Text("决定你的灵魂底色")
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }
                .padding(.top, 40)
                .opacity(viewModel.navigateToMainGame ? 0 : 1) // 离场动画
                
                // 卡片选择区
                HStack(spacing: 20) {
                    // 铁血教官卡片
                    PersonalityCardView(
                        title: "铁血教官",
                        subtitle: "COACH",
                        description: "纪律 · 行动 · 征服",
                        colorTheme: .red,
                        iconName: "flame.fill",
                        isSelected: viewModel.selectedPersonality == "coach",
                        namespace: animationNamespace
                    ) {
                        selectPersonality("coach")
                    }
                    
                    // 避世诗人卡片
                    PersonalityCardView(
                        title: "避世诗人",
                        subtitle: "POET",
                        description: "浪漫 · 灵感 · 自由",
                        colorTheme: .purple,
                        iconName: "wind",
                        isSelected: viewModel.selectedPersonality == "poet",
                        namespace: animationNamespace
                    ) {
                        selectPersonality("poet")
                    }
                }
                .padding(.horizontal)
                .frame(maxHeight: .infinity)
            }
        }
        // 导航跳转
        .navigationDestination(isPresented: $viewModel.navigateToMainGame) {
            MainGameView()
        }
        .navigationBarBackButtonHidden(true)
        .alert("出错了", isPresented: $viewModel.isErrorPresented) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage)
        }
    }
    
    /// 执行选择逻辑
    private func selectPersonality(_ type: String) {
        // 获取当前用户 ID
        // 在真实场景中，应该由 LoginView 传入 ID，或者存储在 AppStorage 中
        // 这里暂时取 Query 到的第一个用户
        guard let currentUser = users.first else {
            viewModel.errorMessage = "未找到当前用户"
            viewModel.isErrorPresented = true
            return
        }
        
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            viewModel.selectPersonality(type, context: modelContext, appleUserId: currentUser.appleUserId)
        }
    }
}

// MARK: - PersonalityCardView

/// 独立的性格卡片组件
struct PersonalityCardView: View {
    let title: String
    let subtitle: String
    let description: String
    let colorTheme: Color
    let iconName: String
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // 卡片背景
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [
                                colorTheme.opacity(0.3),
                                colorTheme.opacity(0.1),
                                Color.black
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                isSelected ? colorTheme : colorTheme.opacity(0.3),
                                lineWidth: isSelected ? 4 : 1
                            )
                    )
                    .shadow(
                        color: isSelected ? colorTheme.opacity(0.6) : .clear,
                        radius: 20, x: 0, y: 0
                    )
                
                VStack(spacing: 20) {
                    // 图标
                    Circle()
                        .fill(colorTheme.opacity(0.2))
                        .frame(width: 80, height: 80)
                        .overlay {
                            Image(systemName: iconName)
                                .font(.system(size: 40))
                                .foregroundStyle(colorTheme)
                                .symbolEffect(.bounce, value: isSelected) // iOS 17+ 符号动画
                        }
                    
                    VStack(spacing: 8) {
                        Text(subtitle)
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(colorTheme.opacity(0.8))
                            .tracking(2)
                        
                        Text(title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                    }
                    
                    // 分割线
                    Rectangle()
                        .fill(colorTheme.opacity(0.5))
                        .frame(height: 1)
                        .padding(.horizontal, 30)
                    
                    Text(description)
                        .font(.footnote)
                        .foregroundStyle(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 10)
                }
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: 400)
            .scaleEffect(isSelected ? 1.05 : 1.0) // 选中放大
            .opacity(isSelected ? 1.0 : 0.8)      // 未选中稍微变暗（此处为了保持并列显示，不做变暗处理，只做放大）
            // 如果选中了其他卡片，当前卡片应该变暗或消失？
            // 简单处理：点击后会有跳转，暂时保持选中状态即可
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

/// 按钮点击缩放效果
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
