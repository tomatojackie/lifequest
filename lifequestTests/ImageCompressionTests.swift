// MARK: - ImageCompressionTests.swift
import XCTest
@testable import lifequest

final class ImageCompressionTests: XCTestCase {
    
    // MARK: - Tests
    
    /// 测试图片压缩到指定宽度
    func testCompressedDataWithMaxWidth() {
        // Given
        let originalSize = CGSize(width: 2048, height: 1536)
        let testImage = createTestImage(size: originalSize)
        let maxWidth: CGFloat = 1024
        
        // When
        let compressedData = testImage.compressedData(maxWidth: maxWidth)
        
        // Then
        XCTAssertNotNil(compressedData, "压缩后的图片数据不应为nil")
        
        if let data = compressedData, let compressedImage = UIImage(data: data) {
            XCTAssertLessThanOrEqual(compressedImage.size.width, maxWidth, 
                                   "压缩后的图片宽度应该小于等于最大宽度")
        }
    }
    
    /// 测试图片压缩质量
    func testCompressedDataWithCompressionQuality() {
        // Given
        let testImage = createTestImage(size: CGSize(width: 1024, height: 1024))
        let highQualityData = testImage.compressedData(maxWidth: 1024, compressionQuality: 1.0)
        let lowQualityData = testImage.compressedData(maxWidth: 1024, compressionQuality: 0.5)
        
        // Then
        if let high = highQualityData, let low = lowQualityData {
            XCTAssertGreaterThan(high.count, low.count, 
                               "高质量压缩的数据应该大于低质量压缩的数据")
        }
    }
    
    /// 测试小图片不放大
    func testSmallImageNotUpscaled() {
        // Given
        let originalSize = CGSize(width: 512, height: 512)
        let testImage = createTestImage(size: originalSize)
        let maxWidth: CGFloat = 1024
        
        // When
        let compressedData = testImage.compressedData(maxWidth: maxWidth)
        
        // Then
        if let data = compressedData, let compressedImage = UIImage(data: data) {
            XCTAssertEqual(compressedImage.size.width, originalSize.width, 
                          "小图片不应该被放大")
        }
    }
    
    /// 测试压缩到指定文件大小
    func testCompressedDataToMaxFileSize() {
        // Given
        let testImage = createTestImage(size: CGSize(width: 2048, height: 2048))
        let maxFileSize = 100 * 1024 // 100KB
        
        // When
        let compressedData = testImage.compressedData(toMaxFileSize: maxFileSize)
        
        // Then
        XCTAssertNotNil(compressedData, "压缩后的图片数据不应为nil")
        
        if let data = compressedData {
            XCTAssertLessThanOrEqual(data.count, maxFileSize, 
                                   "压缩后的文件大小应该小于等于目标大小")
        }
    }
    
    /// 测试性能 - 大图片压缩
    func testCompressionPerformance() {
        // Given
        let largeImage = createTestImage(size: CGSize(width: 4096, height: 4096))
        
        // When & Then
        measure {
            _ = largeImage.compressedData(maxWidth: 1024)
        }
    }
    
    /// 测试压缩后的图片数据有效性
    func testCompressedDataIsValidImage() {
        // Given
        let testImage = createTestImage(size: CGSize(width: 1024, height: 1024))
        
        // When
        let compressedData = testImage.compressedData(maxWidth: 512)
        
        // Then
        if let data = compressedData {
            let compressedImage = UIImage(data: data)
            XCTAssertNotNil(compressedImage, "压缩后的数据应该能够成功转换为UIImage")
        }
    }
    
    /// 测试默认参数
    func testDefaultParameters() {
        // Given
        let testImage = createTestImage(size: CGSize(width: 2048, height: 2048))
        
        // When
        let compressedData = testImage.compressedData()
        
        // Then
        if let data = compressedData, let compressedImage = UIImage(data: data) {
            XCTAssertLessThanOrEqual(compressedImage.size.width, 1024, 
                                   "使用默认参数时，宽度应该小于等于1024")
        }
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage(size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            // 创建渐变颜色，使图片更有实际意义
            let colors = [UIColor.red, UIColor.blue, UIColor.green]
            for (index, color) in colors.enumerated() {
                color.setFill()
                let rect = CGRect(x: 0, y: size.height / 3 * CGFloat(index), 
                                width: size.width, height: size.height / 3)
                context.fill(rect)
            }
        }
    }
}
