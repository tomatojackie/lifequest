// MARK: - AchievementView.swift
import SwiftUI
import SwiftData

struct AchievementView: View {
    @Environment(\.modelContext) private var modelContext
    
    // 假设 UserProgress 是单例或通过 Query 获取
    // 这里使用 Query 获取第一个用户进度
    @Query private var userProgresses: [UserProgress]
    
    var userProgress: UserProgress? {
        userProgresses.first
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                if let progress = userProgress {
                    VStack(spacing: 24) {
                        // 1. 等级概览
                        LevelProgressView(progress: progress)
                            .padding(.horizontal)
                        
                        // 2. 勋章墙
                        VStack(alignment: .leading) {
                            Text("勋章墙")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            BadgeGridView(badges: progress.badges)
                        }
                        
                        // 3. 近期动态 (XP Transaction)
                        VStack(alignment: .leading) {
                            Text("近期动态")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            TransactionListView(transactions: progress.transactions)
                        }
                    }
                    .padding(.vertical)
                } else {
                    ContentUnavailableView("暂无进度", systemImage: "chart.bar.xaxis")
                        .onAppear {
                            // 自动初始化 (如果不存在)
                            if userProgresses.isEmpty {
                                let newProgress = UserProgress()
                                modelContext.insert(newProgress)
                            }
                        }
                }
            }
            .navigationTitle("成就中心")
            .background(Color(uiColor: .systemGroupedBackground))
        }
    }
}

// MARK: - LevelProgressView

struct LevelProgressView: View {
    let progress: UserProgress
    private let engine = XPLevelEngine()
    
    @State private var animatedProgress: Double = 0
    
    var body: some View {
        ZStack {
            // 背景卡片
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "1A1A2E"), Color(hex: "16213E")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
            
            // 装饰纹理
            RoundedRectangle(cornerRadius: 24)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.1), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            
            VStack(spacing: 20) {
                // 等级展示
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CURRENT LEVEL")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.6))
                            .tracking(2)
                        
                        Text("\(progress.currentLevel)")
                            .font(.system(size: 48, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.cyan, .blue],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: .cyan.opacity(0.5), radius: 10, x: 0, y: 0)
                    }
                    
                    Spacer()
                    
                    // XP 概览
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("TOTAL XP")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.4))
                        
                        Text("\(progress.totalXP)")
                            .font(.system(size: 20, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                }
                
                // 进度条区域
                VStack(spacing: 8) {
                    GeometryReader { geo in
                        let currentLevelXP = engine.requiredXP(for: progress.currentLevel)
                        let nextLevelXP = engine.requiredXP(for: progress.currentLevel + 1)
                        let currentXP = progress.totalXP
                        
                        // 计算当前等级段的进度
                        let range = Double(nextLevelXP - currentLevelXP)
                        let completed = Double(currentXP - currentLevelXP)
                        let percent = range > 0 ? max(0, min(completed / range, 1.0)) : 1.0
                        
                        ZStack(alignment: .leading) {
                            // 轨道
                            Capsule()
                                .fill(Color.black.opacity(0.5))
                                .frame(height: 16)
                            
                            // 进度填充
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.blue, .purple, .pink],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * animatedProgress, height: 16)
                                .shadow(color: .purple.opacity(0.5), radius: 5, x: 0, y: 0)
                                .onAppear {
                                    withAnimation(.spring(duration: 1.5)) {
                                        animatedProgress = percent
                                    }
                                }
                                .onChange(of: percent) { _, newValue in
                                    withAnimation(.spring(duration: 1.0)) {
                                        animatedProgress = newValue
                                    }
                                }
                        }
                    }
                    .frame(height: 16)
                    
                    // 下一级提示
                    HStack {
                        Text("Lv.\(progress.currentLevel)")
                            .font(.caption2)
                            .foregroundStyle(.gray)
                        
                        Spacer()
                        
                        let remaining = engine.remainingXP(currentXP: progress.totalXP, level: progress.currentLevel)
                        Text("\(remaining) XP to Lv.\(progress.currentLevel + 1)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.6))
                        
                        Spacer()
                        
                        Text("Lv.\(progress.currentLevel + 1)")
                            .font(.caption2)
                            .foregroundStyle(.gray)
                    }
                }
            }
            .padding(24)
        }
    }
}

// MARK: - BadgeGridView

struct BadgeGridView: View {
    let badges: [AchievementBadge] // 已解锁的勋章
    
    // 所有勋章模板
    private let templates = AchievementBadge.allTemplates
    
    @State private var selectedBadge: AchievementBadge.Template?
    
    let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 16)
    ]
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 20) {
            ForEach(templates) { template in
                let isUnlocked = badges.contains { $0.levelRequirement == template.levelRequirement }
                
                BadgeCard(template: template, isUnlocked: isUnlocked)
                    .onTapGesture {
                        selectedBadge = template
                    }
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 20)
        .alert(item: $selectedBadge) { badge in
            let isUnlocked = badges.contains { $0.levelRequirement == badge.levelRequirement }
            return Alert(
                title: Text(badge.name),
                message: Text("\(badge.description)\n\(isUnlocked ? "已解锁" : "未解锁")"),
                dismissButton: .default(Text("OK"))
            )
        }
    }
}

struct BadgeCard: View {
    let template: AchievementBadge.Template
    let isUnlocked: Bool
    
    @State private var isAnimating = false
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                // 背景光晕
                if isUnlocked {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.orange.opacity(0.3), .clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 50
                            )
                        )
                        .scaleEffect(isAnimating ? 1.2 : 1.0)
                        .opacity(isAnimating ? 0.8 : 0.5)
                }
                
                // 勋章图标容器
                Circle()
                    .fill(
                        LinearGradient(
                            colors: isUnlocked ? [Color(hex: "2C3E50"), Color(hex: "000000")] : [Color.gray.opacity(0.2), Color.gray.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                    .overlay(
                        Circle()
                            .stroke(
                                isUnlocked ? Color.orange.opacity(0.5) : Color.white.opacity(0.1),
                                lineWidth: isUnlocked ? 2 : 1
                            )
                    )
                    .shadow(color: isUnlocked ? .orange.opacity(0.3) : .clear, radius: 10, x: 0, y: 5)
                
                // 图标
                if isUnlocked {
                    Image(systemName: template.iconName)
                        .font(.system(size: 36))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.yellow, .orange],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(.gray.opacity(0.5))
                }
            }
            .onAppear {
                if isUnlocked {
                    withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                        isAnimating = true
                    }
                }
            }
            
            // 名称
            Text(template.name)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isUnlocked ? .primary : .secondary)
                .multilineTextAlignment(.center)
        }
        .grayscale(isUnlocked ? 0 : 1)
        .opacity(isUnlocked ? 1 : 0.6)
    }
}

// MARK: - TransactionListView

struct TransactionListView: View {
    // 仅显示最近 5 条
    let transactions: [XPTransaction]
    
    var sortedTransactions: [XPTransaction] {
        transactions.sorted { $0.timestamp > $1.timestamp }.prefix(5).map { $0 }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            ForEach(sortedTransactions) { transaction in
                HStack {
                    VStack(alignment: .leading) {
                        Text(transaction.source)
                            .font(.body)
                        Text(transaction.timestamp.formatted(date: .omitted, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    Text("+\(transaction.amount) XP")
                        .font(.callout)
                        .fontWeight(.bold)
                        .foregroundStyle(.green)
                }
                .padding()
                
                Divider()
                    .padding(.leading)
            }
            
            if transactions.isEmpty {
                Text("暂无记录")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .background(Color.white)
        .cornerRadius(16)
        .padding(.horizontal)
    }
}

#Preview {
    AchievementView()
        .modelContainer(for: [UserProgress.self, ActiveTask.self, AchievementBadge.self, XPTransaction.self], inMemory: true)
}
