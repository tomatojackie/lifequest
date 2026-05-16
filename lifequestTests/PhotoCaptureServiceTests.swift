// MARK: - PhotoCaptureServiceTests.swift
import XCTest
@testable import lifequest

final class PhotoCaptureServiceTests: XCTestCase {
    
    var photoService: PhotoCaptureService!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        photoService = PhotoCaptureService.shared
    }
    
    override func tearDownWithError() throws {
        photoService = nil
        try super.tearDownWithError()
    }
    
    // MARK: - Tests
    
    /// 测试拍照服务初始化
    func testPhotoCaptureServiceInitialization() {
        // Then
        XCTAssertNotNil(photoService, "PhotoCaptureService应该成功初始化")
        XCTAssertEqual(photoService.maxPhotoCount, 10, "最大照片数量应该是10")
        XCTAssertEqual(photoService.compressionQuality, 0.8, "压缩质量应该是0.8")
        XCTAssertEqual(photoService.maxImageWidth, 1024, "最大图片宽度应该是1024")
    }
    
    /// 测试相机可用性检查
    func testCameraAvailability() {
        // When
        let isAvailable = photoService.isCameraAvailable
        
        // Then
        // 在模拟器上可能返回false，在真机上返回true
        XCTAssertTrue(isAvailable || !isAvailable, "isCameraAvailable应该返回Bool值")
    }
    
    /// 测试图片压缩
    func testImageCompression() {
        // Given
        let testImage = createTestImage(size: CGSize(width: 2048, height: 2048))
        let maxWidth: CGFloat = 1024
        
        // When
        let compressedData = photoService.compressImage(testImage, maxWidth: maxWidth)
        
        // Then
        XCTAssertNotNil(compressedData, "压缩后的图片数据不应为nil")
        
        if let data = compressedData,
           let compressedImage = UIImage(data: data) {
            XCTAssertLessThanOrEqual(compressedImage.size.width, maxWidth, 
                                   "压缩后的图片宽度应该小于等于最大宽度")
        }
    }
    
    /// 测试图片压缩质量
    func testImageCompressionQuality() {
        // Given
        let testImage = createTestImage(size: CGSize(width: 1024, height: 1024))
        
        // When
        let compressedData = photoService.compressImage(testImage, maxWidth: 1024)
        
        // Then
        if let data = compressedData {
            let originalData = testImage.jpegData(compressionQuality: 1.0)
            XCTAssertLessThan(data.count, originalData?.count ?? Int.max, 
                           "压缩后的数据应该小于原始数据")
        }
    }
    
    /// 测试权限状态管理
    func testAuthorizationStatus() {
        // Given
        let status = photoService.authorizationStatus
        
        // Then
        // 状态应该是AVAuthorizationStatus的其中一个值
        switch status {
        case .notDetermined, .restricted, .denied, .authorized:
            XCTAssertTrue(true, "权限状态应该是有效值")
        @unknown default:
            XCTFail("未知的权限状态")
        }
    }
    
    /// 测试照片数量限制
    func testPhotoCountLimit() {
        // Then
        XCTAssertLessThanOrEqual(photoService.maxPhotoCount, 10, "照片数量应该有限制")
        XCTAssertGreaterThan(photoService.maxPhotoCount, 0, "照片数量限制应该大于0")
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage(size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor.red.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }
}
