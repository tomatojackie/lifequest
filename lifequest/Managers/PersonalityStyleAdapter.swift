// MARK: - PersonalityStyleAdapter.swift
import SwiftUI

/// 个性类型
enum PersonalityType {
    case coach // 教练型
    case poet  // 诗意型
    
    // 默认
    static let `default`: PersonalityType = .poet
}

/// 个性风格适配器
/// 根据 PersonalityType 动态调整 UI 和交互风格
struct PersonalityStyleAdapter {
    
    let type: PersonalityType
    
    // MARK: - Styles
    
    /// 动画风格
    var animationStyle: Animation {
        switch type {
        case .coach:
            return .interactiveSpring(response: 0.3, dampingFraction: 0.5) // 快、弹
        case .poet:
            return .easeInOut(duration: 0.8) // 慢、柔和
        }
    }
    
    /// 字体设计
    var fontDesign: Font.Design {
        switch type {
        case .coach:
            return .rounded // 现代、直接 (或 .monospaced)
        case .poet:
            return .serif   // 传统、优雅
        }
    }
    
    /// 强调色
    var accentColor: Color {
        switch type {
        case .coach:
            return .orange // 活力
        case .poet:
            return .purple // 神秘
        }
    }
    
    /// 边框圆角
    var cornerRadius: CGFloat {
        switch type {
        case .coach:
            return 4 // 锋利
        case .poet:
            return 16 // 圆润
        }
    }
    
    /// 边框线宽
    var borderWidth: CGFloat {
        switch type {
        case .coach:
            return 3 // 粗犷
        case .poet:
            return 1 // 精细
        }
    }
    
    /// 文案修饰符
    /// - Parameter text: 原始文案
    /// - Returns: 修饰后的文案
    func toneModifier(for text: String) -> String {
        switch type {
        case .coach:
            return text.uppercased() + "!" // 强调、命令
        case .poet:
            return text // 保持原样，或添加省略号...
        }
    }
}
