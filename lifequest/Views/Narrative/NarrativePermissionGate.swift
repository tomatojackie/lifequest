// MARK: - NarrativePermissionGate.swift
import SwiftUI

struct NarrativePermissionGate: View {
    // 模拟检测状态
    @State private var isLocalModelSupported: Bool = true // 假设 iOS 26 设备支持
    @State private var isAppleIntelligenceEnabled: Bool = true // 假设已开启
    
    var body: some View {
        Group {
            if isLocalModelSupported && isAppleIntelligenceEnabled {
                // 状态正常，显示内容（这里作为一个占位符或 CheckView）
                // 实际使用时，通常在父视图中根据此状态决定是否显示 LifeStoryView
                ContentUnavailableView("本地智能已就绪", systemImage: "brain.head.profile", description: Text("你可以开始生成命运传记。"))
            } else {
                ContentUnavailableView {
                    Label("需要开启本地智能", systemImage: "exclamationmark.triangle")
                } description: {
                    Text("为了保护隐私，LIFE QUEST 仅使用设备端算力生成故事。请在设置中开启 Apple Intelligence 并确保设备支持。")
                } actions: {
                    Button("去设置") {
                        // 打开设置 URL
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
            }
        }
        .onAppear {
            checkCapabilities()
        }
    }
    
    private func checkCapabilities() {
        // 模拟检测逻辑
        // 在 iOS 26 中，这里可能调用 FoundationModels.isSupported
        self.isLocalModelSupported = true 
        self.isAppleIntelligenceEnabled = true
    }
}

#Preview {
    NarrativePermissionGate()
}
