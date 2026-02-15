
import SwiftUI
import SwiftData
import PhotosUI

struct ProfileEditView: View {
    @Bindable var userProgress: UserProgress
    @Environment(\.dismiss) private var dismiss
    
    // Avatar Selection
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    
    // Predefined Styles
    private let availableStyles = [
        "避世诗人",
        "铁血教练"
    ]
    
    var body: some View {
        NavigationStack {
            Form {
                // Section 1: Avatar
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 12) {
                            if let avatarData = userProgress.avatarData,
                               let uiImage = UIImage(data: avatarData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(AppTheme.Colors.accentPrimary, lineWidth: 2))
                            } else {
                                Circle()
                                    .fill(AppTheme.Colors.surface)
                                    .frame(width: 100, height: 100)
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 40))
                                            .foregroundStyle(AppTheme.Colors.textTertiary)
                                    )
                            }
                            
                            PhotosPicker(selection: $selectedItem, matching: .images) {
                                Text("更换头像")
                                    .font(AppTheme.Typography.caption())
                                    .foregroundStyle(AppTheme.Colors.accentPrimary)
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                
                // Section 2: Basic Info
                Section(header: Text("基本信息")) {
                    TextField("用户名", text: $userProgress.username)
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                }
                
                // Section 3: Style
                Section(header: Text("个人风格")) {
                    Picker("选择风格", selection: $userProgress.userStyle) {
                        ForEach(availableStyles, id: \.self) { style in
                            Text(style).tag(style)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
                
                // Section 4: Personal Tags
                Section(header: Text("个人标签")) {
                    ForEach(FocusCategory.allCases) { category in
                        Button {
                            toggleCategory(category)
                        } label: {
                            HStack {
                                Text("\(category.emoji) \(category.rawValue)")
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                                Spacer()
                                if userProgress.preferences.contains(category.rawValue) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(AppTheme.Colors.accentPrimary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("编辑资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.Colors.accentPrimary)
                }
            }
            .onChange(of: selectedItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self) {
                        userProgress.avatarData = data
                    }
                }
            }
        }
    }
    
    private func toggleCategory(_ category: FocusCategory) {
        if userProgress.preferences.contains(category.rawValue) {
            userProgress.preferences.removeAll { $0 == category.rawValue }
        } else {
            userProgress.preferences.append(category.rawValue)
        }
    }
}
