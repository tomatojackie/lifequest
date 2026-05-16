# LifeQuest Project Memory

## 项目概况
- iOS 26.2 应用，使用 SwiftUI + SwiftData
- Xcode 26.2, Swift 5.0 (SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor, SWIFT_APPROACHABLE_CONCURRENCY = YES)
- 目标设备: iPhone 17 Pro
- Bundle ID: tmt.lifequest
- Development Team: XD9PXV9HBH

## 项目架构
- 使用 PBXFileSystemSynchronizedRootGroup（Xcode 26 新特性）自动管理文件
- Models 层: SwiftData @Model (UserProfile, ActiveTask, UserProgress, AchievementBadge, XPTransaction, PlayerTitle, TitleHistoryRecord, MilestoneRecord, LifeStoryRecord)
- ViewModels 层: @Observable 模式（注意: TarotAnimationCoordinator 用的是旧 @StateObject + ObservableObject）
- Managers 层: 各种业务引擎（Achievement, Title, XP, Tarot, Context 等）
- Views 层: SwiftUI 视图

## 已知技术债务
- CLGeocoder 在 iOS 26 deprecated，需迁移到 MKReverseGeocodingRequest
- UIImagePickerController deprecated since iOS 17，需迁移到 PhotosPicker
- SpeechRecognitionService 中 .record 和 inputNode deprecated since iOS 17

## 用户偏好
- 模拟器使用 iPhone 17 Pro
