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
        TabView(selection: Bindable(flowController).selectedTab) {
            ProfileHomeView() // Left: Profile
                .tag(0)
                .ignoresSafeArea(edges: .top)
            
            iOS26TaskListView() // Right: Quest List
                .tag(1)
                .ignoresSafeArea(edges: .top)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .safeAreaInset(edge: .bottom) {
            CustomTabBar(flowController: flowController, viewState: viewState)
        }
        .environment(viewState)
        .fullScreenCover(isPresented: $viewState.isTarotSheetPresented) {
            TarotDrawView()
                .environment(flowController)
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
        ZStack(alignment: .top) {
            // 1. Bar Background & Tabs
            HStack(spacing: 0) {
                // Left Tab: Profile
                TabBarItem(
                    icon: "person.circle",
                    label: "我的",
                    isActive: flowController.selectedTab == 0
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        flowController.selectedTab = 0
                    }
                }
                .frame(maxWidth: .infinity)
                
                // Spacer for Center Button
                Spacer()
                    .frame(width: 80)
                
                // Right Tab: Tasks
                TabBarItem(
                    icon: "checkmark.circle",
                    label: "任务",
                    isActive: flowController.selectedTab == 1
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        flowController.selectedTab = 1
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 24)
            .frame(height: 48) // Ultra slim height
            .background(Color(uiColor: .systemBackground)) // Pure background color
            .background(
                // Top border line
                VStack {
                    Divider()
                        .background(Color.black.opacity(0.05))
                    Spacer()
                }
            )
            
            // 2. Center Action Button
            CenterActionButton(viewState: viewState)
                .offset(y: -16) // Slight floating effect
        }
        // Global Background Extension
        .background(
            Rectangle()
                .fill(Color(uiColor: .systemBackground))
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - Components

struct TabBarItem: View {
    let icon: String
    let label: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                // Icon
                Image(systemName: isActive ? icon + ".fill" : icon)
                    .font(.system(size: 22, weight: isActive ? .medium : .regular))
                    .foregroundStyle(isActive ? AppTheme.Colors.accentPrimary : .gray.opacity(0.6))
                    .scaleEffect(isActive ? 1.05 : 1.0) // Slight scale animation
                
                // Label
                Text(label)
                    .font(.system(size: 11, weight: isActive ? .medium : .regular))
                    .foregroundStyle(isActive ? AppTheme.Colors.textPrimary : .gray.opacity(0.6))
                
                // Active Indicator
                if isActive {
                    Capsule()
                        .fill(AppTheme.Colors.accentPrimary)
                        .frame(width: 20, height: 2)
                        .offset(y: 2)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Color.clear.frame(height: 2)
                }
            }
            .frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct CenterActionButton: View {
    var viewState: MainViewState
    
    // Animation States
    @State private var isPressing = false
    @State private var progress: CGFloat = 0.0
    @State private var timer: Timer?
    
    // Constants
    private let buttonSize: CGFloat = 52
    private let longPressDuration: TimeInterval = 0.8
    
    var body: some View {
        ZStack {
            // 1. Progress Ring (Background)
            Circle()
                .stroke(Color.gray.opacity(0.1), lineWidth: 3)
                .frame(width: buttonSize + 8, height: buttonSize + 8)
            
            // 2. Progress Ring (Active)
            if isPressing {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: buttonSize + 8, height: buttonSize + 8)
                    .animation(.linear(duration: 0.1), value: progress)
            }
            
            // 3. Main Button Circle
            Circle()
                .fill(
                    LinearGradient(
                        colors: [.blue.opacity(0.9), .purple.opacity(0.9)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: buttonSize, height: buttonSize)
                .shadow(color: .purple.opacity(0.3), radius: 8, x: 0, y: 4) // Soft glow
                .scaleEffect(isPressing ? 0.95 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isPressing)
            
            // 4. Icons
            ZStack {
                // Subtle "+" outline behind
                Image(systemName: "plus")
                    .font(.system(size: 28, weight: .ultraLight))
                    .foregroundStyle(.white.opacity(0.3))
                    .rotationEffect(.degrees(isPressing ? 45 : 0)) // Rotate to X on press
                
                // Main Sparkle Icon
                Image(systemName: "sparkles")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .opacity(isPressing ? 0.5 : 1.0) // Fade out slightly to reveal plus
            }
        }
        // Interaction
        .onLongPressGesture(minimumDuration: longPressDuration, pressing: { pressing in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressing = pressing
            }
            if pressing {
                startProgress()
            } else {
                resetProgress()
            }
        }, perform: {
            // Long Press Completed -> Add Task
            triggerFeedback(style: .heavy)
            viewState.isManualTaskSheetPresented = true
            resetProgress()
        })
        // Tap Gesture (Standard)
        .onTapGesture {
            // Tap -> Tarot
            triggerFeedback(style: .medium)
            viewState.isTarotSheetPresented = true
            // Ensure any long press state is reset just in case
            resetProgress()
        }
    }
    
    private func startProgress() {
        progress = 0
        timer?.invalidate()
        let interval = 0.05
        let steps = longPressDuration / interval
        let stepIncrement = 1.0 / steps
        
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            if progress < 1.0 {
                progress += CGFloat(stepIncrement)
            } else {
                timer?.invalidate()
            }
        }
    }
    
    private func resetProgress() {
        timer?.invalidate()
        progress = 0
        isPressing = false
    }
    
    private func triggerFeedback(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}
