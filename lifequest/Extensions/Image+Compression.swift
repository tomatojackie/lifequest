// MARK: - Image+Compression.swift
import Foundation
import UIKit

/// UIImage扩展 - 提供图片压缩功能
extension UIImage {
    /// 压缩图片到指定宽度（保持宽高比）
    /// - Parameters:
    ///   - maxWidth: 最大宽度，默认1024px
    ///   - compressionQuality: JPEG压缩质量，默认0.8
    /// - Returns: 压缩后的图片数据（JPEG格式）
    func compressedData(maxWidth: CGFloat = 1024, compressionQuality: CGFloat = 0.8) -> Data? {
        // 计算新的图片尺寸
        let originalSize = self.size
        var newSize = originalSize
        
        // 如果图片宽度超过最大宽度，则缩放
        if originalSize.width > maxWidth {
            let ratio = maxWidth / originalSize.width
            newSize = CGSize(width: maxWidth, height: originalSize.height * ratio)
        }
        
        // 缩放图片
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        self.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        // 转换为JPEG数据
        return resizedImage?.jpegData(compressionQuality: compressionQuality)
    }
    
    /// 压缩图片到指定文件大小（近似）
    /// - Parameters:
    ///   - maxFileSizeInBytes: 最大文件大小（字节）
    ///   - maxWidth: 最大宽度
    /// - Returns: 压缩后的图片数据
    func compressedData(toMaxFileSize maxFileSizeInBytes: Int, maxWidth: CGFloat = 1024) -> Data? {
        // 先按宽度压缩
        guard let data = self.compressedData(maxWidth: maxWidth, compressionQuality: 1.0) else {
            return nil
        }
        
        // 如果已经小于目标大小，直接返回
        if data.count <= maxFileSizeInBytes {
            return data
        }
        
        // 二分查找合适的压缩质量
        var minQuality: CGFloat = 0.0
        var maxQuality: CGFloat = 1.0
        var bestData: Data? = nil
        
        for _ in 0..<10 { // 最多迭代10次
            let currentQuality = (minQuality + maxQuality) / 2.0
            guard let currentData = self.compressedData(maxWidth: maxWidth, compressionQuality: currentQuality) else {
                break
            }
            
            if currentData.count <= maxFileSizeInBytes {
                bestData = currentData
                minQuality = currentQuality
            } else {
                maxQuality = currentQuality
            }
        }
        
        return bestData ?? data
    }
}
