// MARK: - LoginView.swift
import SwiftUI
import AuthenticationServices
import SwiftData

/// 登录页面
/// 包含 Apple 登录按钮及导航逻辑
struct LoginView: View {
    // 使用 @State 保持 ViewModel 生命周期
    @State private var viewModel = LoginViewModel()
    
    // 获取 SwiftData 上下文
    @Environment(\.modelContext) private var modelContext
    // 获取当前颜色模式
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        NavigationStack(path: $viewModel.navigationPath) {
            ZStack {
                // 背景组件
                LoginBackgroundView()
                
                VStack(spacing: 30) {
                    Spacer()
                    
                    // 标题组件
                    LoginTitleView()
                    
                    Spacer()
                    
                    // Apple 登录按钮
                    SignInWithAppleButton(.signIn) { request in
                        // 请求获取用户全名和邮箱（虽然主要使用 ID）
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        // 处理登录结果
                        viewModel.handleSignIn(result: result, modelContext: modelContext)
                    }
                    .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                    .frame(height: 50)
                    .padding(.horizontal, 40)
                    
                    // 临时开发者登录按钮
                    Button {
                        viewModel.simulateDeveloperLogin(modelContext: modelContext)
                    } label: {
                        HStack {
                            Image(systemName: "wrench.and.screwdriver")
                            Text("Developer Login (Jackie)")
                        }
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.vertical, 12)
                        .padding(.horizontal, 24)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .padding(.bottom, 60)
                }
            }
            // 导航目标配置
            .navigationDestination(for: LoginViewModel.NavigationDestination.self) { destination in
                switch destination {
                case .personalitySelection:
                    PersonalitySelectionView()
                case .mainGame:
                    MainGameView()
                }
            }
            // 错误弹窗
            .alert("登录错误", isPresented: $viewModel.isErrorPresented) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage)
            }
        }
    }
}

// MARK: - Subcomponents

/// 登录页背景组件
struct LoginBackgroundView: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color.black,
                Color.indigo.opacity(0.6),
                Color.purple.opacity(0.4)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

/// 登录页标题组件
struct LoginTitleView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Welcome to")
                .font(.title2)
                .fontWeight(.medium)
                .foregroundStyle(.white.opacity(0.8))
            
            Text("LIFE QUEST")
                .font(.system(size: 48, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, .cyan],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .cyan.opacity(0.5), radius: 10, x: 0, y: 5)
        }
    }
}
