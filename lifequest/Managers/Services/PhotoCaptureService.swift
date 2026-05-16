// MARK: - PhotoCaptureService.swift
import Foundation
import UIKit
import AVFoundation
import SwiftUI

/// 拍照服务 - 封装系统相机功能，提供拍照和图片压缩
@Observable
final class PhotoCaptureService: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    static let shared = PhotoCaptureService()
    
    // MARK: - Properties
    private var imagePicker: UIImagePickerController?
    private var completionHandler: ((Data?) -> Void)?
    
    // MARK: - Published Properties
    var isPresentingPicker: Bool = false
    var errorMessage: String?
    var authorizationStatus: AVAuthorizationStatus = .notDetermined
    
    // MARK: - Constants
    let maxPhotoCount = 10
    let compressionQuality: CGFloat = 0.8
    let maxImageWidth: CGFloat = 1024
    
    // MARK: - Initialization
    private override init() {
        super.init()
    }
    
    // MARK: - Authorization
    
    /// 请求相机权限
    func requestCameraPermission() async -> AVAuthorizationStatus {
        await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .video) { granted in
                let status = AVCaptureDevice.authorizationStatus(for: .video)
                Task { @MainActor in
                    self.authorizationStatus = status
                }
                continuation.resume(returning: status)
            }
        }
    }
    
    /// 检查相机权限状态
    func checkCameraPermission() {
        authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    }
    
    /// 检查相机是否可用
    var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }
    
    // MARK: - Photo Capture
    
    /// 显示相机拍照界面
    func presentCamera(from viewController: UIViewController? = nil, completion: @escaping (Data?) -> Void) {
        self.completionHandler = completion
        
        // 检查权限
        guard authorizationStatus == .authorized else {
            errorMessage = "相机权限被拒绝，请在设置中开启权限"
            completion(nil)
            return
        }
        
        // 检查相机是否可用
        guard isCameraAvailable else {
            errorMessage = "相机不可用"
            completion(nil)
            return
        }
        
        // 创建图片选择器
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        picker.cameraCaptureMode = .photo
        picker.cameraFlashMode = .auto
        self.imagePicker = picker
        
        // 显示图片选择器
        if let presentingVC = viewController ?? getTopViewController() {
            presentingVC.present(picker, animated: true) {
                Task { @MainActor in
                    self.isPresentingPicker = true
                }
            }
        }
    }
    
    /// 压缩图片到指定宽度
    func compressImage(_ image: UIImage, maxWidth: CGFloat = 1024) -> Data? {
        // 计算新的图片尺寸
        let originalSize = image.size
        var newSize = originalSize
        
        if originalSize.width > maxWidth {
            let ratio = maxWidth / originalSize.width
            newSize = CGSize(width: maxWidth, height: originalSize.height * ratio)
        }
        
        // 缩放图片
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        // 转换为JPEG数据
        return resizedImage?.jpegData(compressionQuality: compressionQuality)
    }
    
    // MARK: - UIImagePickerControllerDelegate
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        // 获取原始图片
        if let image = info[.originalImage] as? UIImage {
            // 压缩图片
            if let compressedData = compressImage(image, maxWidth: maxImageWidth) {
                completionHandler?(compressedData)
            } else {
                errorMessage = "图片压缩失败"
                completionHandler?(nil)
            }
        } else {
            errorMessage = "无法获取图片"
            completionHandler?(nil)
        }
        
        // 关闭图片选择器
        picker.dismiss(animated: true) {
            Task { @MainActor in
                self.isPresentingPicker = false
                self.imagePicker = nil
            }
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        completionHandler?(nil)
        
        picker.dismiss(animated: true) {
            Task { @MainActor in
                self.isPresentingPicker = false
                self.imagePicker = nil
            }
        }
    }
    
    // MARK: - Helper Methods
    
    /// 获取当前顶层视图控制器
    private func getTopViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first(where: { $0.isKeyWindow }) ?? windowScene.windows.first else {
            return nil
        }
        
        var topController = window.rootViewController
        while let presentedController = topController?.presentedViewController {
            topController = presentedController
        }
        
        return topController
    }
}

// MARK: - SwiftUI Integration
extension PhotoCaptureService {
    /// 创建SwiftUI视图修饰符来显示相机
    func presentCameraWithSwiftUI(completion: @escaping (Data?) -> Void) {
        self.completionHandler = completion
        
        // 检查权限
        guard authorizationStatus == .authorized else {
            errorMessage = "相机权限被拒绝，请在设置中开启权限"
            completion(nil)
            return
        }
        
        // 检查相机是否可用
        guard isCameraAvailable else {
            errorMessage = "相机不可用"
            completion(nil)
            return
        }
        
        // 创建图片选择器
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        picker.cameraCaptureMode = .photo
        self.imagePicker = picker
        
        // 显示图片选择器
        if let presentingVC = getTopViewController() {
            presentingVC.present(picker, animated: true) {
                Task { @MainActor in
                    self.isPresentingPicker = true
                }
            }
        }
    }
}
