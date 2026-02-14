// MARK: - AppTheme.swift
import SwiftUI

/// LIFE QUEST 设计系统
/// 风格：简洁高级、去游戏化、强调留白
/// 核心原则：
/// 1. 灰阶为主，低饱和色彩为辅
/// 2. 无发光、无强渐变
/// 3. iOS 原生字体排印
/// 4. 极简卡片与微弱阴影
struct AppTheme {
    
    // MARK: - Colors (颜色系统)
    
    struct Colors {
        // 背景色
        static let background = Color(uiColor: .systemGroupedBackground) // 浅灰/深灰自适应
        static let surface = Color(uiColor: .secondarySystemGroupedBackground) // 卡片背景
        
        // 文本色
        static let textPrimary = Color.primary
        static let textSecondary = Color.secondary
        static let textTertiary = Color(uiColor: .tertiaryLabel)
        
        // 强调色 (低饱和度)
        // 莫兰迪色系风格
        static let accentPrimary = Color(hex: "5D5C61") // 深灰紫
        static let accentSecondary = Color(hex: "7395AE") // 灰蓝
        static let accentTertiary = Color(hex: "B1A296") // 暖灰
        
        // 功能色
        static let success = Color(hex: "557B83") // 灰绿
        static let warning = Color(hex: "E5D5A6") // 灰黄
        static let error = Color(hex: "A67B80") // 灰红
    }
    
    // MARK: - Typography (字体系统)
    
    struct Typography {
        
        // 标题
        static func display(size: CGFloat = 34) -> Font {
            .system(size: size, weight: .semibold, design: .default)
        }
        
        static func header(size: CGFloat = 22) -> Font {
            .system(size: size, weight: .medium, design: .default)
        }
        
        // 正文
        static func body(size: CGFloat = 17) -> Font {
            .system(size: size, weight: .regular, design: .default)
        }
        
        static func caption(size: CGFloat = 13) -> Font {
            .system(size: size, weight: .regular, design: .default)
        }
        
        // 数字 (等宽或圆体视场景而定，这里保持默认简洁)
        static func number(size: CGFloat = 17, weight: Font.Weight = .regular) -> Font {
            .system(size: size, weight: weight, design: .default)
        }
    }
    
    // MARK: - Layout & Effects (布局与特效)
    
    struct Style {
        static let cornerRadius: CGFloat = 16
        static let padding: CGFloat = 20
        static let cardShadow: Color = Color.black.opacity(0.03)
        static let shadowRadius: CGFloat = 8
        static let shadowY: CGFloat = 2
    }
}

// MARK: - Component Modifiers

extension View {
    /// 应用标准卡片样式
    func standardCardStyle() -> some View {
        self
            .background(AppTheme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Style.cornerRadius))
            .shadow(
                color: AppTheme.Style.cardShadow,
                radius: AppTheme.Style.shadowRadius,
                x: 0,
                y: AppTheme.Style.shadowY
            )
    }
    
    /// 应用主标题样式
    func primaryHeaderStyle() -> some View {
        self
            .font(AppTheme.Typography.display())
            .foregroundStyle(AppTheme.Colors.textPrimary)
    }
    
    /// 应用次级文本样式
    func secondaryTextStyle() -> some View {
        self
            .font(AppTheme.Typography.caption())
            .foregroundStyle(AppTheme.Colors.textSecondary)
    }
}
