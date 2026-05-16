// MARK: - PhotoCaptureView.swift
import SwiftUI
import UIKit
import AVFoundation

/// 拍照视图组件 - 可重用的SwiftUI视图，处理拍照交互
struct PhotoCaptureView: View {
    @Environment(\.dismiss) private var dismiss
    private let photoService = PhotoCaptureService.shared
    @State private var photos: [Data] = []
    @State private var showPermissionAlert = false
    @State private var showLimitAlert = false
    
    let maxPhotoCount = 10
    
    var onPhotoAdded: ((Data) -> Void)?
    var onPhotoRemoved: ((Int) -> Void)?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // 顶部关闭按钮区域（在NavigationStack中由toolbar处理）
                
                // 照片网格
                if !photos.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(photos.indices, id: \.self) { index in
                                photoThumbnail(at: index)
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                    .frame(height: 100)
                }
                
                Spacer()
                
                // 拍照按钮 - 居中大按钮
                if photos.count < maxPhotoCount {
                    VStack(spacing: 16) {
                        Button(action: capturePhoto) {
                            VStack(spacing: 12) {
                                Image(systemName: "camera.viewfinder")
                                    .font(.system(size: 48, weight: .light))
                                
                                Text("Take a Photo")
                                    .font(.system(size: 17, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 160)
                            .background(
                                LinearGradient(
                                    colors: [Color.blue, Color.purple.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        // 计数提示
                        Text("\(photos.count)/\(maxPhotoCount) photos")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 20)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.green)
                        Text("Photo limit reached (\(maxPhotoCount))")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // 错误提示
                if let errorMessage = photoService.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
            .padding(.vertical, 20)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Add Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                if !photos.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") {
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
        }
        .alert("需要相机权限", isPresented: $showPermissionAlert) {
            Button("去设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("取消", role: .cancel) { }
        } message: {
            Text("请在设置中开启相机权限，以便拍摄任务照片")
        }
        .alert("照片数量已达上限", isPresented: $showLimitAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text("每个任务最多只能添加 \(maxPhotoCount) 张照片")
        }
        .task {
            photoService.checkCameraPermission()
        }
    }
    
    // MARK: - Photo Thumbnail View
    
    private func photoThumbnail(at index: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            // 照片缩略图
            if let image = UIImage(data: photos[index]) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .cornerRadius(8)
                    .clipped()
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 72, height: 72)
            }
            
            // 删除按钮
            Button(action: {
                removePhoto(at: index)
            }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.white)
                    .background(Circle().fill(Color.black.opacity(0.6)))
            }
            .offset(x: 4, y: -4)
        }
    }
    
    // MARK: - Actions
    
    private func capturePhoto() {
        // 检查权限
        switch photoService.authorizationStatus {
        case .authorized:
            presentCamera()
            
        case .notDetermined:
            // 请求权限
            Task {
                let status = await photoService.requestCameraPermission()
                if status == .authorized {
                    await MainActor.run {
                        presentCamera()
                    }
                }
            }
            
        case .denied, .restricted:
            showPermissionAlert = true
            
        @unknown default:
            showPermissionAlert = true
        }
    }
    
    private func presentCamera() {
        photoService.presentCameraWithSwiftUI { photoData in
            if let data = photoData {
                addPhoto(data)
            }
        }
    }
    
    private func addPhoto(_ photoData: Data) {
        guard photos.count < maxPhotoCount else {
            showLimitAlert = true
            return
        }
        
        photos.append(photoData)
        onPhotoAdded?(photoData)
    }
    
    private func removePhoto(at index: Int) {
        guard index < photos.count else { return }
        photos.remove(at: index)
        onPhotoRemoved?(index)
    }
    
    // MARK: - Public Methods
    
    /// 设置现有照片（用于编辑模式）
    func setPhotos(_ newPhotos: [Data]) {
        photos = newPhotos
    }
    
    /// 获取所有照片
    func getPhotos() -> [Data] {
        photos
    }
}

// MARK: - Preview
#Preview {
    PhotoCaptureView { photoData in
        print("Photo added: \(photoData.count) bytes")
    } onPhotoRemoved: { index in
        print("Photo removed at index: \(index)")
    }
    .padding()
}
