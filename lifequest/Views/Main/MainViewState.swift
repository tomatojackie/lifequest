// MARK: - MainViewState.swift
import SwiftUI
import Observation

@Observable
final class MainViewState {
    var selectedPageIndex: Int = 0
    var isTarotSheetPresented: Bool = false
    var isManualTaskSheetPresented: Bool = false
    var isActionMenuPresented: Bool = false
    var hasDrawnTarotToday: Bool = false
    
    init() {}
}
