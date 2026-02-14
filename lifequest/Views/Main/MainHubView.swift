// MARK: - MainHubView.swift
import SwiftUI

/// 游戏主控中心
/// 玩家的主要交互界面，连接各个游戏功能模块
struct MainHubView: View {
    // MARK: - Dependencies
    
    @Environment(AppFlowController.self) private var flowController
    
    // MARK: - State
    
    @State private var showAchievements = false
    @State private var showTasks = false
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            // 背景
            LinearGradient(
                colors: [
                    Color(hex: "0F0C29"), // 深蓝黑
                    Color(hex: "302B63"), // 深紫
                    Color(hex: "24243E")  // 深灰蓝
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                // 顶部标题区域
                VStack(spacing: 8) {
                    Text("LIFE QUEST")
                        .font(.system(size: 36, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.cyan, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: .cyan.opacity(0.5), radius: 10, x: 0, y: 0)
                    
                    Text("探索人生")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.cyan.opacity(0.8), .purple.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: .purple.opacity(0.3), radius: 5, x: 0, y: 0)
                    
                    Text("Ready for your adventure?")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.6))
                        .tracking(2)
                        .padding(.top, 4)
                }
                .padding(.top, 60)
                
                Spacer()
                
                // 核心功能区
                VStack(spacing: 24) {
                    // 1. 抽取今日命运 (主要行动)
                    MainHubButton(
                        title: "抽取今日命运",
                        icon: "sparkles",
                        style: .primary
                    ) {
                        flowController.goToTarotDraw()
                    }
                    
                    // 2. 当前任务
                    MainHubButton(
                        title: "当前任务",
                        icon: "checklist",
                        style: .secondary
                    ) {
                        showTasks = true
                    }
                    
                    // 3. 查看成就
                    MainHubButton(
                        title: "查看成就",
                        icon: "trophy.fill",
                        style: .secondary
                    ) {
                        showAchievements = true
                    }
                    
                    // 3. 环境状态
                    MainHubButton(
                        title: "环境状态",
                        icon: "cloud.sun.fill",
                        style: .secondary
                    ) {
                        // TODO: 打开环境面板
                        print("Open Environment Status")
                    }
                }
                .padding(.horizontal, 40)
                
                Spacer()
                
                // 底部状态栏 (装饰性)
                HStack {
                    StatusIndicator(label: "SYNC", isActive: true)
                    Spacer()
                    StatusIndicator(label: "NETWORK", isActive: true)
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
        .sheet(isPresented: $showAchievements) {
            AchievementView()
        }
        .sheet(isPresented: $showTasks) {
            ActiveTaskListView()
        }
    }
}

// MARK: - Subcomponents

/// 主页按钮样式枚举
enum MainHubButtonStyle {
    case primary
    case secondary
}

/// 主页功能按钮组件
struct MainHubButton: View {
    let title: String
    let icon: String
    let style: MainHubButtonStyle
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .frame(width: 30)
                
                Text(title)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .opacity(0.5)
            }
            .foregroundStyle(.white)
            .padding(.vertical, 16)
            .padding(.horizontal, 24)
            .background(backgroundView)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: shadowColor, radius: 8, x: 0, y: 4)
        }
    }
    
    @ViewBuilder
    private var backgroundView: some View {
        switch style {
        case .primary:
            LinearGradient(
                colors: [Color.cyan.opacity(0.8), Color.blue.opacity(0.8)],
                startPoint: .leading,
                endPoint: .trailing
            )
        case .secondary:
            Color.white.opacity(0.1)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                )
        }
    }
    
    private var shadowColor: Color {
        switch style {
        case .primary:
            return Color.cyan.opacity(0.3)
        case .secondary:
            return Color.black.opacity(0.2)
        }
    }
}

/// 底部状态指示器
struct StatusIndicator: View {
    let label: String
    let isActive: Bool
    
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isActive ? Color.green : Color.red)
                .frame(width: 6, height: 6)
                .shadow(color: isActive ? .green : .clear, radius: 4)
            
            Text(label)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
        }
    }
}


