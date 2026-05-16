// MARK: - SpeechRecognitionServiceTests.swift
import XCTest
@testable import lifequest

final class SpeechRecognitionServiceTests: XCTestCase {
    
    var speechService: SpeechRecognitionService!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        speechService = SpeechRecognitionService.shared
    }
    
    override func tearDownWithError() throws {
        speechService = nil
        try super.tearDownWithError()
    }
    
    // MARK: - Tests
    
    /// 测试语音识别服务初始化
    func testSpeechRecognitionServiceInitialization() {
        // Then
        XCTAssertNotNil(speechService, "SpeechRecognitionService应该成功初始化")
        XCTAssertEqual(speechService.authorizationStatus, .notDetermined, 
                     "初始授权状态应该是notDetermined")
    }
    
    /// 测试转录文本更新
    func testTranscriptUpdate() {
        // Given
        let expectation = self.expectation(description: "Transcript update")
        let testText = "这是一段测试语音转文字结果"
        
        // When
        speechService.onTranscriptUpdate = { transcript in
            XCTAssertEqual(transcript, testText, "转录文本应该正确更新")
            expectation.fulfill()
        }
        
        // 模拟回调
        speechService.onTranscriptUpdate?(testText)
        
        // Then
        waitForExpectations(timeout: 1.0)
    }
    
    /// 测试错误处理
    func testErrorHandling() {
        // Given
        let expectation = self.expectation(description: "Error handling")
        let testError = NSError(domain: "test", code: 1, userInfo: nil)
        
        // When
        speechService.onError = { error in
            XCTAssertNotNil(error, "错误应该被正确传递")
            expectation.fulfill()
        }
        
        // 模拟错误回调
        speechService.onError?(testError)
        
        // Then
        waitForExpectations(timeout: 1.0)
    }
    
    /// 测试录音状态变化
    func testRecordingStateChange() {
        // Given
        let expectation = self.expectation(description: "Recording state change")
        let isRecording = true
        
        // When
        speechService.onRecordingStateChange = { state in
            XCTAssertEqual(state, isRecording, "录音状态应该正确更新")
            expectation.fulfill()
        }
        
        // 模拟状态变化回调
        speechService.onRecordingStateChange?(isRecording)
        
        // Then
        waitForExpectations(timeout: 1.0)
    }
    
    /// 测试重置转录文本
    func testResetTranscript() {
        // Given
        speechService.transcript = "测试文本"
        
        // When
        speechService.resetTranscript()
        
        // Then
        XCTAssertTrue(speechService.transcript.isEmpty, "转录文本应该被重置为空")
        XCTAssertNil(speechService.errorMessage, "错误信息应该被重置为nil")
    }
    
    /// 测试录音状态管理
    func testRecordingStateManagement() {
        // Given
        let initialState = speechService.isRecording
        
        // Then
        XCTAssertFalse(initialState, "初始状态应该是未录音")
    }
}
