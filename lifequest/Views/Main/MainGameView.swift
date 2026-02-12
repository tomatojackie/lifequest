// MARK: - MainGameView.swift
import SwiftUI

/// 主游戏页面（非首次登录展示）
struct MainGameView: View {
    var body: some View {
        ZStack {
            // 深色渐变背景
            LinearGradient(
                colors: [Color.blue.opacity(0.3), Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack {
                Text("LIFE QUEST")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                
                Spacer()
                
                Text("探索人生")
                    .font(.title2)
                    .foregroundStyle(.white.opacity(0.8))
                
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}
