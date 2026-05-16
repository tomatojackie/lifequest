// MARK: - EnvironmentDebugView.swift
import SwiftUI

/// LIFE QUEST 环境感知调试视图 (HUD 风格)
/// 用于实时监控 ContextMonitor 的状态
struct EnvironmentDebugView: View {
    // MARK: - Properties
    
    // 直接观察单例，Swift 6 + @Observable 支持这种方式
    private var contextMonitor = ContextMonitor.shared
    
    @State private var isCollapsed: Bool = false
    @State private var isRefreshing: Bool = false
    
    // MARK: - Body
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            headerView
            
            if !isCollapsed {
                Divider()
                    .background(Color.white.opacity(0.3))
                
                // Content
                contentView
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(width: 280)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.black.opacity(0.75))
                .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .padding()
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isCollapsed)
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Image(systemName: "cpu")
                .foregroundColor(.green)
            Text("ENV_MONITOR")
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Spacer()
            
            // Refresh Button
            Button(action: refreshAction) {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
                    .foregroundColor(isRefreshing ? .yellow : .white.opacity(0.8))
                    .rotationEffect(.degrees(isRefreshing ? 360 : 0))
                    .animation(isRefreshing ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: isRefreshing)
            }
            .disabled(isRefreshing)
            .padding(.trailing, 8)
            
            // Collapse Button
            Button(action: { isCollapsed.toggle() }) {
                Image(systemName: isCollapsed ? "chevron.down" : "chevron.up")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
    }
    
    private var contentView: some View {
        VStack(alignment: .leading, spacing: 12) {
            let context = contextMonitor.currentContext
            
            // Location Info
            Group {
                infoRow(icon: "mappin.circle.fill", label: "CITY", value: context.city)
                infoRow(icon: "building.2.fill", label: "TYPE", value: context.semanticLocationType.rawValue.uppercased())
            }
            
            Divider().background(Color.white.opacity(0.2))
            
            // Weather Info
            Group {
                infoRow(icon: weatherIcon(for: context.weatherCondition), 
                        label: "WEATHER", 
                        value: context.weatherCondition.rawValue.uppercased())
                
                infoRow(icon: "thermometer", 
                        label: "TEMP", 
                        value: String(format: "%.1f°C", context.temperature))
                
                infoRow(icon: context.isDaylight ? "sun.max.fill" : "moon.fill", 
                        label: "CYCLE", 
                        value: context.isDaylight ? "DAY" : "NIGHT")
            }
            
            Divider().background(Color.white.opacity(0.2))
            
            // Tags
            VStack(alignment: .leading, spacing: 4) {
                Text("ACTIVE TAGS")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.gray)
                
                FlowLayout(spacing: 4) {
                    ForEach(context.environmentTags, id: \.self) { tag in
                        Text(tag.uppercased())
                            .font(.system(size: 9, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .foregroundColor(.green)
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.green.opacity(0.4), lineWidth: 0.5)
                            )
                    }
                }
            }
        }
        .padding(12)
    }
    
    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .frame(width: 16)
                .foregroundColor(.white.opacity(0.6))
            
            Text(label)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.gray)
                .frame(width: 50, alignment: .leading)
            
            Text(value)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white)
                .lineLimit(1)
            
            Spacer()
        }
    }
    
    private func refreshAction() {
        guard !isRefreshing else { return }
        isRefreshing = true
        
        Task {
            // 强制刷新
            await contextMonitor.refresh(force: true)
            
            // 模拟一点延迟以展示动画 (如果请求太快)
            try? await Task.sleep(nanoseconds: 500_000_000)
            
            await MainActor.run {
                isRefreshing = false
            }
        }
    }
    
    private func weatherIcon(for condition: LQWeatherCondition) -> String {
        switch condition {
        case .sunny: return "sun.max.fill"
        case .cloudy: return "cloud.fill"
        case .rainy: return "cloud.rain.fill"
        case .heavyRain: return "cloud.heavyrain.fill"
        case .storm: return "cloud.bolt.rain.fill"
        case .snow: return "snow"
        case .fog: return "cloud.fog.fill"
        case .windy: return "wind"
        case .unknown: return "questionmark.circle"
        }
    }
}

// MARK: - FlowLayout Helper
/// 简单的流式布局 helper
struct FlowLayout: Layout {
    var spacing: CGFloat
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        if let lastRow = rows.last {
            return CGSize(width: proposal.width ?? 0, height: lastRow.maxY)
        }
        return .zero
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        for row in rows {
            for item in row.items {
                item.view.place(at: CGPoint(x: bounds.minX + item.x, y: bounds.minY + row.y), proposal: .unspecified)
            }
        }
    }
    
    private struct LayoutItem {
        var view: LayoutSubview
        var x: CGFloat
    }
    
    private struct Row {
        var items: [LayoutItem]
        var y: CGFloat
        var height: CGFloat
        var maxY: CGFloat { y + height }
    }
    
    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var currentRowItems: [LayoutItem] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var currentRowHeight: CGFloat = 0
        let maxWidth = proposal.width ?? .infinity
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            
            if currentX + size.width > maxWidth && !currentRowItems.isEmpty {
                // New row
                rows.append(Row(items: currentRowItems, y: currentY, height: currentRowHeight))
                currentY += currentRowHeight + spacing
                currentX = 0
                currentRowItems = []
                currentRowHeight = 0
            }
            
            currentRowItems.append(LayoutItem(view: subview, x: currentX))
            currentRowHeight = max(currentRowHeight, size.height)
            currentX += size.width + spacing
        }
        
        if !currentRowItems.isEmpty {
            rows.append(Row(items: currentRowItems, y: currentY, height: currentRowHeight))
        }
        
        return rows
    }
}

#Preview {
    ZStack {
        Color.gray
        EnvironmentDebugView()
    }
}
