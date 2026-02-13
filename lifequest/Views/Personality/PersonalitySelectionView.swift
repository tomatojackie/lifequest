// MARK: - PersonalitySelectionView.swift
import SwiftUI
import SwiftData

/// 性格选择页面
/// 展示“铁血教官”与“避世诗人”供用户选择
struct PersonalitySelectionView: View {
    @State private var viewModel = PersonalitySelectionViewModel()
    @Environment(\.modelContext) private var modelContext
    @Environment(AppFlowController.self) private var flowController
    @Namespace private var animationNamespace
    
    // 查询当前用户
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
                
                // 卡片选择区
                HStack(spacing: 20) {
                    // 铁血教官卡片
                    PersonalityCardView(
                        title: "铁血教官",
                        subtitle: "COACH",
                        description: "纪律 · 行动 · 征服",
                        colorTheme: Color.red,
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
                        colorTheme: Color.purple,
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
        guard let currentUser = users.first else {
            viewModel.errorMessage = "未找到当前用户"
            viewModel.isErrorPresented = true
            return
        }
        
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            // 触发动画更新（虽然 viewModel 内部也是异步，但这里先设置状态）
            viewModel.selectedPersonality = type
        }
        
        Task {
            let success = await viewModel.selectPersonality(type, context: modelContext, appleUserId: currentUser.appleUserId)
            if success {
                await MainActor.run {
                    flowController.goToMainHub()
                }
            }
        }
    }
}
