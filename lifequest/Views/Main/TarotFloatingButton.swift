// MARK: - TarotFloatingButton.swift
import SwiftUI

struct TarotFloatingButton: View {
    @Environment(MainViewState.self) private var viewState
    @State private var isPulsing = false
    
    var body: some View {
        Button(action: {
            // 触发轻微震动反馈
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            
            // 打开塔罗页面
            viewState.isTarotSheetPresented = true
        }) {
            ZStack {
                // 按钮主体 (极简风格：半透明 + 细边框)
                Circle()
                    .fill(.ultraThinMaterial) // 半透明磨砂质感
                    .frame(width: 56, height: 56)
                    .overlay(
                        Circle()
                            .strokeBorder(AppTheme.Colors.textPrimary.opacity(0.1), lineWidth: 1) // 极细边框
                    )
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4) // 极弱阴影
                
                // 图标 (简洁)
                Image(systemName: "sparkles") // 或者 "eye"
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .scaleEffect(isPulsing ? 1.1 : 1.0)
                    .opacity(isPulsing ? 1.0 : 0.7)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear {
            withAnimation(
                .easeInOut(duration: 3.0)
                .repeatForever(autoreverses: true)
            ) {
                isPulsing = true
            }
        }
    }
}
