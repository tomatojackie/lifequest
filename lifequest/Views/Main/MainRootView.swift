// MARK: - MainRootView.swift
import SwiftUI
import SwiftData

struct MainRootView: View {
    // MARK: - Dependencies
    @Environment(AppFlowController.self) private var flowController
    
    // MARK: - State
    @State private var viewState = MainViewState()
    
    // MARK: - Body
    var body: some View {
        ZStack {
            // 背景层 (防止 TabView 切换时的闪烁)
            Color.black.ignoresSafeArea()
            
            // 主内容分页
            TabView(selection: Bindable(flowController).selectedTab) {
                ProfileHomeView()
                    .tag(0)
                    .ignoresSafeArea()
                
                iOS26TaskListView() // New iOS 26 Dashboard
                    .tag(1)
                    .ignoresSafeArea()
            }
            .tabViewStyle(.page(indexDisplayMode: .never)) // 隐藏默认指示器，使用自定义或无
            .ignoresSafeArea()
            
            // 底部悬浮按钮
            VStack {
                Spacer()
                TarotFloatingButton()
                    .padding(.bottom, 10) // Moved down slightly
            }
            
            // 自定义分页指示器 (可选)
            VStack {
                Spacer()
                HStack(spacing: 8) {
                    ForEach(0..<2) { index in
                        Circle()
                            .fill(flowController.selectedTab == index ? Color.white : Color.white.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .animation(.spring, value: flowController.selectedTab)
                    }
                }
                .padding(.bottom, 100) // 位于按钮上方
            }
        }
        .environment(viewState)
        .fullScreenCover(isPresented: $viewState.isTarotSheetPresented) {
            // 这里应该展示 TarotDrawView，但需注意 Navigation 包含关系
            // 假设 TarotDrawView 自身处理了导航或不需要 NavigationStack
            // 如果 TarotDrawView 依赖 AppFlowController 的 phase，可能需要适配
            // 这里直接展示 TarotDrawView
            TarotDrawView()
                .environment(flowController) // 传递 FlowController
        }
    }
}
