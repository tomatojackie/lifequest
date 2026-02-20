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
        ZStack(alignment: .bottom) {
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
            .tabViewStyle(.page(indexDisplayMode: .never)) // 隐藏默认指示器
            .ignoresSafeArea()
            
            // 自定义底部导航栏
            CustomTabBar(flowController: flowController, viewState: viewState)
                .padding(.bottom, 0) // 适配安全区域
        }
        .environment(viewState)
        .fullScreenCover(isPresented: $viewState.isTarotSheetPresented) {
            TarotDrawView()
                .environment(flowController) // 传递 FlowController
        }
        .sheet(isPresented: $viewState.isManualTaskSheetPresented) {
            ManualTaskAddView()
        }
    }
}

// MARK: - Custom Tab Bar
struct CustomTabBar: View {
    var flowController: AppFlowController
    var viewState: MainViewState
    
    var body: some View {
        ZStack {
            // 背景容器
            HStack(spacing: 0) {
                // 左侧区域 (Task Tab)
                HStack {
                    TabBarItem(
                        icon: "sparkles.rectangle.stack",
                        title: "任务",
                        isActive: flowController.selectedTab == 1
                    ) {
                        withAnimation(.smooth) {
                            flowController.selectedTab = 1
                        }
                    }
                    Spacer() // Push Task to left
                }
                .frame(maxWidth: .infinity)
                
                Spacer()
                    .frame(width: 60) // 给中间按钮留出空间
                
                // 右侧区域 (Add Action + Profile Tab)
                HStack {
                    // Manual Add Button
                    TabBarItem(
                        icon: "plus.circle",
                        title: "添加",
                        isActive: false
                    ) {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        viewState.isManualTaskSheetPresented = true
                    }
                    
                    Spacer() // Space between Add and Profile
                    
                    // Profile Tab
                    TabBarItem(
                        icon: "person.crop.circle",
                        title: "我的",
                        isActive: flowController.selectedTab == 0
                    ) {
                        withAnimation(.smooth) {
                            flowController.selectedTab = 0
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .frame(height: 80)
            .background(.thinMaterial)
            .clipShape(Capsule())
            .shadow(color: Color.black.opacity(0.1), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            
            // 中间：核心动作按钮 (悬浮)
            CoreActionButton {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                viewState.isTarotSheetPresented = true
            }
            .offset(y: -25) // 向上悬浮
        }
    }
}

struct TabBarItem: View {
    let icon: String
    let title: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: isActive ? .semibold : .regular))
                    .symbolEffect(.bounce, value: isActive) // iOS 17+ 动画
                
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundColor(isActive ? .purple : .gray.opacity(0.8))
            .contentShape(Rectangle()) // 增加点击区域
        }
    }
}

struct CoreActionButton: View {
    let action: () -> Void
    @State private var isPulsing = false
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // 外发光 (Breathing)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.purple.opacity(0.4), .blue.opacity(0.4)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)
                    .scaleEffect(isPulsing ? 1.15 : 1.0)
                    .opacity(isPulsing ? 0.5 : 0.2)
                
                // 按钮主体
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(uiColor: .systemBackground), Color(uiColor: .secondarySystemBackground)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56) // 缩小尺寸
                    .shadow(color: .purple.opacity(0.3), radius: 8, x: 0, y: 4)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.purple.opacity(0.6), .blue.opacity(0.6)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    )
                
                // 图标
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear {
            withAnimation(
                .easeInOut(duration: 2.5)
                .repeatForever(autoreverses: true)
            ) {
                isPulsing = true
            }
        }
    }
}
