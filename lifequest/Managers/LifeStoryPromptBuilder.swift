// MARK: - LifeStoryPromptBuilder.swift
import Foundation

struct LifeStoryPromptBuilder {
    
    /// 构建史诗感人生故事 Prompt
    /// - Parameters:
    ///   - userProgress: 用户进度
    ///   - titleHistory: 称号历史
    ///   - milestones: 里程碑记录
    /// - Returns: 结构化 Prompt
    static func build(
        userProgress: UserProgress,
        titleHistory: [TitleHistoryRecord],
        milestones: [MilestoneRecord]
    ) -> String {
        
        // 1. 提取核心数据
        let level = userProgress.currentLevel
        let totalXP = userProgress.totalXP
        let currentTitle = userProgress.activeTitle?.name ?? "无名旅者"
        
        // 2. 筛选最近 5 条里程碑
        let recentMilestones = milestones
            .sorted { $0.timestamp > $1.timestamp }
            .prefix(5)
            .sorted { $0.timestamp < $1.timestamp } // 按时间正序排列以便叙事
        
        // 3. 提取称号变更历史 (最近 3 个)
        let recentTitles = titleHistory
            .sorted { $0.unlockedAt > $1.unlockedAt }
            .prefix(3)
            .map { $0.titleName }
        
        // 4. 构建 Prompt 结构
        var prompt = """
        [Role]
        你是一位史诗传记作家，擅长用宏大、命运感强烈的笔触记录英雄的旅程。
        
        [Task]
        根据以下数据，撰写一段关于这位冒险者的传记片段。
        
        [Data]
        - 当前身份: \(currentTitle) (等级 \(level))
        - 积累经验: \(totalXP) XP
        - 曾经的荣耀: \(recentTitles.joined(separator: ", "))
        
        [Recent Events]
        """
        
        if recentMilestones.isEmpty {
            prompt += "\n- 旅程刚刚开始，命运的齿轮正在转动。"
        } else {
            for milestone in recentMilestones {
                let dateStr = milestone.timestamp.formatted(date: .numeric, time: .omitted)
                prompt += "\n- \(dateStr): \(milestone.title) - \(milestone.milestoneDescription)"
            }
        }
        
        prompt += """
        
        [Rules]
        1. 风格：史诗感、命运感、神秘。
        2. 视角：第三人称（"冒险者"、"行者"、"他/她"），绝对不要使用第二人称（"你"）。
        3. 长度：控制在 300 字左右。
        4. 重点：将离散的事件串联成一段连贯的命运叙事，强调成长与挑战。
        5. 结尾：给出一句关于未来的神秘预言。
        
        [Output]
        仅输出故事内容，不要包含任何解释或标题。
        """
        
        // 截断保护 (虽然逻辑上不太可能超，但为了满足 1500 字符限制)
        if prompt.count > 1500 {
            return String(prompt.prefix(1500))
        }
        
        return prompt
    }
}
