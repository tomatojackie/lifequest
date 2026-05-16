// MARK: - GitIntegrationService.swift
import Foundation
import SwiftUI

/// Git集成服务 - 使用Process调用git命令，实现自动提交
@Observable
final class GitIntegrationService {
    static let shared = GitIntegrationService()
    
    // MARK: - Properties
    var repositoryPath: String {
        // 动态获取应用所在目录作为 Git 仓库路径
        let fileManager = FileManager.default
        if let bundlePath = Bundle.main.resourcePath {
            var path = bundlePath
            // 向上查找到包含 .git 目录的路径
            while path != "/" {
                if fileManager.fileExists(atPath: path + "/.git") {
                    return path
                }
                path = (path as NSString).deletingLastPathComponent
            }
        }
        // 默认使用当前工作目录
        return fileManager.currentDirectoryPath
    }
    
    // MARK: - Published Properties
    var isCommitting: Bool = false
    var lastCommitMessage: String?
    var lastError: String?
    
    // MARK: - Initialization
    private init() {}
    
    // MARK: - Public Methods
    
    /// 提交任务完成到Git
    /// - Parameter task: 已完成的任务
    /// - Throws: Git操作失败的错误
    func commitTask(_ task: ActiveTask) async throws {
        guard !isCommitting else { return }
        
        isCommitting = true
        defer { isCommitting = false }
        
        // 1. 检查git仓库是否存在
        let gitPath = repositoryPath + "/.git"
        guard FileManager.default.fileExists(atPath: gitPath) else {
            throw GitError.repositoryNotFound
        }
        
        do {
            // 2. git add .
            try runGitCommand(["add", "."])
            
            // 3. 创建提交信息
            let commitMessage = "Complete task: \(task.title) (+ \(task.xpReward) XP)"
            lastCommitMessage = commitMessage
            
            // 4. git commit -m "..."
            try runGitCommand(["commit", "-m", commitMessage])
            
            // 5. 清除之前的错误
            lastError = nil
            
        } catch let error as GitError {
            lastError = error.localizedDescription
            throw error
        } catch {
            let gitError = GitError.commandFailed(error.localizedDescription)
            lastError = gitError.localizedDescription
            throw gitError
        }
    }
    
    /// 推送更改到远程仓库（可选）
    func pushIfNeeded() async throws {
        do {
            try runGitCommand(["push"])
        } catch {
            throw GitError.commandFailed("Push failed: \(error.localizedDescription)")
        }
    }
    
    /// 检查Git仓库状态
    func checkGitStatus() -> Bool {
        let gitPath = repositoryPath + "/.git"
        return FileManager.default.fileExists(atPath: gitPath)
    }
    
    // MARK: - Private Methods
    
    private func runGitCommand(_ arguments: [String]) throws {
#if os(macOS)
        let process = Process()
        let pipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = arguments
        process.currentDirectoryPath = repositoryPath
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""
            
            if process.terminationStatus != 0 {
                throw GitError.commandFailed(output.isEmpty ? "Unknown error" : output)
            }
            
        } catch let error as GitError {
            throw error
        } catch {
            throw GitError.commandFailed(error.localizedDescription)
        }
#else
        // Git integration is only available on macOS
        throw GitError.commandFailed("Git integration is only available on macOS")
#endif
    }
    
    /// 处理Git错误，返回用户友好的错误信息
    func handleGitError(_ error: Error) -> String {
        if let gitError = error as? GitError {
            switch gitError {
            case .repositoryNotFound:
                return "未找到Git仓库，请确保项目目录正确初始化了Git"
            case .commandFailed(let message):
                if message.contains("not a git repository") {
                    return "该目录不是Git仓库，请先运行 'git init' 初始化仓库"
                } else if message.contains("user.name") || message.contains("user.email") {
                    return "Git用户信息未配置，请运行 'git config user.name' 和 'git config user.email' 进行配置"
                } else if message.contains("nothing to commit") {
                    return "没有需要提交的更改"
                } else {
                    return "Git操作失败: \(message)"
                }
            }
        }
        return "未知错误: \(error.localizedDescription)"
    }
}

// MARK: - Error Handling
extension GitIntegrationService {
    enum GitError: LocalizedError {
        case repositoryNotFound
        case commandFailed(String)
        
        var errorDescription: String? {
            switch self {
            case .repositoryNotFound:
                return "未找到Git仓库"
            case .commandFailed(let message):
                return "Git命令执行失败: \(message)"
            }
        }
    }
}

// MARK: - SwiftUI Integration
extension GitIntegrationService {
    /// 显示Git提交结果的Alert
    static func showCommitResult(on viewController: UIViewController?, success: Bool, message: String?) {
        guard let viewController = viewController else { return }
        
        let alert = UIAlertController(
            title: success ? "提交成功" : "提交失败",
            message: message ?? (success ? "任务已成功提交到Git仓库" : "请检查Git配置后重试"),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "确定", style: .default))
        
        if !success {
            alert.addAction(UIAlertAction(title: "去配置", style: .default) { _ in
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            })
        }
        
        viewController.present(alert, animated: true)
    }
}
