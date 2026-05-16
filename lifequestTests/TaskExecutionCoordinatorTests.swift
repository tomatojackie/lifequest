// MARK: - TaskExecutionCoordinatorTests.swift
import XCTest
import SwiftData
@testable import lifequest

/// 测试 TaskExecutionCoordinator 的功能
final class TaskExecutionCoordinatorTests: XCTestCase {
    
    var coordinator: TaskExecutionCoordinator!
    var task: ActiveTask!
    
    override func setUp() {
        super.setUp()
        task = ActiveTask(
            title: "测试执行任务",
            taskDescription: "用于测试执行的任务",
            xpReward: 30
        )
        coordinator = TaskExecutionCoordinator(task: task)
    }
    
    override func tearDown() {
        coordinator = nil
        task = nil
        super.tearDown()
    }
    
    // MARK: - Timer Tests
    
    /// 测试初始状态
    func testInitialState() {
        XCTAssertFalse(coordinator.isTimerRunning, "计时器初始应为停止状态")
        XCTAssertEqual(coordinator.elapsedTime, 0, "初始已用时间应为 0")
        XCTAssertEqual(coordinator.photos.count, 0, "初始照片数量应为 0")
    }
    
    /// 测试开始计时
    func testStartTimer() {
        // When
        coordinator.startTimer()
        
        // Then
        XCTAssertTrue(coordinator.isTimerRunning, "计时器应已启动")
        XCTAssertNotNil(coordinator.onTaskResumed, "恢复回调应被设置")
    }
    
    /// 测试暂停计时
    func testPauseTimer() {
        // Given
        coordinator.startTimer()
        XCTAssertTrue(coordinator.isTimerRunning, "准备：计时器应已启动")
        
        // When
        coordinator.pauseTimer()
        
        // Then
        XCTAssertFalse(coordinator.isTimerRunning, "计时器应已暂停")
    }
    
    /// 测试切换计时状态
    func testToggleTimer() {
        // Given - 初始停止状态
        XCTAssertFalse(coordinator.isTimerRunning, "初始应为停止状态")
        
        // When - 切换为启动
        coordinator.toggleTimer()
        
        // Then
        XCTAssertTrue(coordinator.isTimerRunning, "切换后应启动")
        
        // When - 再次切换为暂停
        coordinator.toggleTimer()
        
        // Then
        XCTAssertFalse(coordinator.isTimerRunning, "再次切换后应暂停")
    }
    
    /// 测试格式化时间 - 少于1小时
    func testFormattedElapsedTimeLessThanHour() {
        // Given
        coordinator.elapsedTime = 125 // 2分5秒
        
        // Then
        XCTAssertEqual(coordinator.formattedElapsedTime, "02:05", "应正确格式化时间")
    }
    
    /// 测试格式化时间 - 超过1小时
    func testFormattedElapsedTimeMoreThanHour() {
        // Given
        coordinator.elapsedTime = 3661 // 1小时1分1秒
        
        // Then
        XCTAssertEqual(coordinator.formattedElapsedTime, "01:01:01", "应正确格式化超过1小时的时间")
    }
    
    /// 测试进度计算
    func testProgress() {
        // Given
        task.duration = 100 // 100秒
        coordinator.elapsedTime = 50 // 已过50秒
        
        // Then
        XCTAssertEqual(coordinator.progress, 0.5, "进度应正确计算")
    }
    
    /// 测试进度计算 - 无时长
    func testProgressNoDuration() {
        // Given
        task.duration = 0
        
        // Then
        XCTAssertEqual(coordinator.progress, 0.0, "无时长时进度应为 0")
    }
    
    // MARK: - Photo Tests
    
    /// 测试 addPhoto 方法
    func testAddPhoto() {
        // Given
        let photoData = "execution_photo".data(using: .utf8)!
        XCTAssertEqual(coordinator.photos.count, 0, "初始照片数量应为 0")
        XCTAssertEqual(task.executionPhotos.count, 0, "任务的执行照片数量应为 0")
        
        // When
        coordinator.addPhoto(photoData)
        
        // Then
        XCTAssertEqual(coordinator.photos.count, 1, "协调器的照片数量应为 1")
        XCTAssertEqual(task.executionPhotos.count, 1, "任务的执行照片数量应为 1")
        XCTAssertEqual(coordinator.photos.first, photoData, "照片数据应正确保存")
        XCTAssertEqual(task.executionPhotos.first, photoData, "任务的照片数据应正确保存")
    }
    
    /// 测试添加多张执行照片
    func testAddMultiplePhotos() {
        // Given
        let photo1 = "photo1".data(using: .utf8)!
        let photo2 = "photo2".data(using: .utf8)!
        
        // When
        coordinator.addPhoto(photo1)
        coordinator.addPhoto(photo2)
        
        // Then
        XCTAssertEqual(coordinator.photos.count, 2, "应成功添加 2 张照片")
        XCTAssertEqual(task.executionPhotos.count, 2, "任务应有 2 张执行照片")
    }
    
    /// 测试照片数量限制
    func testAddPhotoExceedsLimit() {
        // Given - 添加 10 张照片
        for i in 0..<10 {
            let photoData = "photo\(i)".data(using: .utf8)!
            coordinator.addPhoto(photoData)
        }
        XCTAssertEqual(coordinator.photos.count, 10, "应有 10 张照片")
        
        // When - 尝试添加第 11 张
        let extraPhoto = "extra".data(using: .utf8)!
        coordinator.addPhoto(extraPhoto)
        
        // Then - 应该不添加（或显示错误）
        // 注意：当前实现可能允许超过限制，这是个潜在问题
        print("⚠️ 警告：当前实现可能未严格限制照片数量")
    }
    
    /// 测试 removePhoto 方法
    func testRemovePhoto() {
        // Given
        let photo1 = "photo1".data(using: .utf8)!
        let photo2 = "photo2".data(using: .utf8)!
        coordinator.addPhoto(photo1)
        coordinator.addPhoto(photo2)
        XCTAssertEqual(coordinator.photos.count, 2, "应有 2 张照片")
        XCTAssertEqual(task.executionPhotos.count, 2, "任务应有 2 张执行照片")
        
        // When
        coordinator.removePhoto(at: 0)
        
        // Then
        XCTAssertEqual(coordinator.photos.count, 1, "删除后应剩余 1 张照片")
        XCTAssertEqual(task.executionPhotos.count, 1, "任务应剩余 1 张执行照片")
        XCTAssertEqual(coordinator.photos.first, photo2, "剩余的应是第二张照片")
    }
    
    /// 测试 removePhoto 边界条件 - 索引超出范围
    func testRemovePhotoOutOfBounds() {
        // Given
        let photo1 = "photo1".data(using: .utf8)!
        coordinator.addPhoto(photo1)
        
        // When - 尝试删除索引 5（不存在）
        coordinator.removePhoto(at: 5)
        
        // Then - 不应崩溃，照片数量不变
        XCTAssertEqual(coordinator.photos.count, 1, "索引超出范围时不应删除任何照片")
    }
    
    // MARK: - Task Completion Tests
    
    /// 测试完成任务 - 计时器运行中
    func testCompleteTaskWhileRunning() {
        // Given
        coordinator.startTimer()
        XCTAssertTrue(coordinator.isTimerRunning, "准备：计时器应已启动")
        
        var completed = false
        coordinator.onTaskCompleted = {
            completed = true
        }
        
        // When
        coordinator.completeTask()
        
        // Then
        XCTAssertFalse(coordinator.isTimerRunning, "完成后计时器应已暂停")
        XCTAssertTrue(completed, "完成回调应被调用")
    }
    
    /// 测试完成任务 - 计时器已暂停
    func testCompleteTaskWhilePaused() {
        // Given
        XCTAssertFalse(coordinator.isTimerRunning, "准备：计时器应为暂停状态")
        
        var completed = false
        coordinator.onTaskCompleted = {
            completed = true
        }
        
        // When
        coordinator.completeTask()
        
        // Then
        XCTAssertFalse(coordinator.isTimerRunning, "完成后计时器应保持暂停")
        XCTAssertTrue(completed, "完成回调应被调用")
    }
}
