// MARK: - RootView.swift
import SwiftUI
import SwiftData

/// 应用根视图
/// 负责根据全局状态 AppPhase 切换主页面
/// 不使用 NavigationStack 进行核心流程管理，而是通过状态机驱动的视图切换
struct RootView: View {
    // MARK: - Dependencies
    
    // 从环境注入的流程控制器
    @Environment(AppFlowController.self) private var flowController
    @Environment(\.modelContext) private var modelContext
    
    // MARK: - Body
    
    var body: some View {
        Group {
            switch flowController.currentPhase {
            case .loading:
                // 加载过渡页
                loadingView
                
            case .login:
                LoginView()
                    .transition(.opacity)
                
            case .personalitySelection:
                PersonalitySelectionView()
                    .transition(.opacity)
                
            case .mainHub:
                MainRootView()
                    .transition(.opacity)
                
            case .tarotDraw:
                TarotDrawView()
                    .transition(.asymmetric(insertion: .move(edge: .bottom), removal: .opacity))
                
            case .tarotResult:
                TarotResultView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: flowController.currentPhase)
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ProgressView()
                .tint(.white)
                .scaleEffect(1.5)
        }
    }
}
