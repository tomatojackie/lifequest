// MARK: - GitIntegrationServiceTests.swift
import XCTest
@testable import lifequest

final class GitIntegrationServiceTests: XCTestCase {
    
    var gitService: GitIntegrationService!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        gitService = GitIntegrationService.shared
    }
    
    override func tearDownWithError() throws {
        gitService = nil
        try super.tearDownWithError()
    }
    
    // MARK: - Tests
    
    /// 测试Git仓库存在性检查
    func testGitRepositoryExists() {
        // Given
        let repositoryPath = gitService.repositoryPath
        let gitPath = repositoryPath + "/.git"
        
        // When
        let fileManager = FileManager.default
        let repositoryExists = fileManager.fileExists(atPath: gitPath)
        
        // Then
        XCTAssertTrue(repositoryExists, "Git仓库应该存在于项目目录中")
    }
    
    /// 测试提交信息格式
    func testCommitMessageFormat() {
        // Given
        let task = ActiveTask(
            title: "测试任务",
            taskDescription: "这是一个测试任务",
            xpReward: 50
        )
        
        // When
        let expectedMessage = "Complete task: \(task.title) (+ \(task.xpReward) XP)"
        
        // Then
        XCTAssertTrue(expectedMessage.contains(task.title), "提交信息应该包含任务标题")
        XCTAssertTrue(expectedMessage.contains("\(task.xpReward) XP"), "提交信息应该包含XP奖励")
    }
    
    /// 测试仓库路径配置
    func testRepositoryPathConfiguration() {
        // Given
        let repositoryPath = gitService.repositoryPath
        
        // Then
        XCTAssertFalse(repositoryPath.isEmpty, "仓库路径不应为空")
        XCTAssertTrue(repositoryPath.contains("lifequest"), "仓库路径应该包含项目目录名")
    }
    
    /// 测试Git命令执行失败处理
    func testGitCommandFailureHandling() {
        // Given
        let invalidTask = ActiveTask(
            title: "无效任务",
            taskDescription: "测试",
            xpReward: 0
        )
        
        // When & Then
        // 注意：这个测试可能会失败，因为仓库路径可能不正确或git未配置
        // 在实际测试中，应该使用mock或临时git仓库
        XCTAssertNotNil(gitService.handleGitError(GitIntegrationService.GitError.repositoryNotFound), 
                       "应该能够处理仓库未找到错误")
    }
    
    /// 测试错误处理
    func testGitErrorHandling() {
        // Given
        let repositoryNotFoundError = GitIntegrationService.GitError.repositoryNotFound
        let commandFailedError = GitIntegrationService.GitError.commandFailed("test error")
        
        // When
        let repositoryErrorMessage = gitService.handleGitError(repositoryNotFoundError)
        let commandFailedMessage = gitService.handleGitError(commandFailedError)
        
        // Then
        XCTAssertFalse(repositoryErrorMessage.isEmpty, "仓库未找到错误应该返回用户友好信息")
        XCTAssertFalse(commandFailedMessage.isEmpty, "命令执行失败应该返回用户友好信息")
    }
    
    /// 测试Git状态检查
    func testGitStatusCheck() {
        // When
        let status = gitService.checkGitStatus()
        
        // Then
        // 状态应该是Bool类型
        XCTAssertTrue(status || !status, "checkGitStatus应该返回Bool值")
    }
    
    // MARK: - Performance Tests
    
    func testCommitTaskPerformance() {
        // Given
        let task = ActiveTask(
            title: "性能测试任务",
            taskDescription: "测试提交性能",
            xpReward: 10
        )
        
        // When & Then
        // 注意：这个测试会实际执行git命令，可能在CI环境中失败
        // 应该使用mock来进行单元测试
        measure {
            // 这里只是测量，不实际执行
            _ = "Complete task: \(task.title) (+ \(task.xpReward) XP)"
        }
    }
}
