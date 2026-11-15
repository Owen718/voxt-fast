// ReadinessMonitor.swift
// What still stands between the user and a working dictation, most important first.

import SwiftUI
import Combine

enum ReadinessIssue: Equatable, Identifiable {
    case microphonePermission
    case accessibilityPermission
    case speechModelMissing(repo: String)
    case cleanupModelMissing(repo: String)

    var id: String {
        switch self {
        case .microphonePermission: return "microphone"
        case .accessibilityPermission: return "accessibility"
        case .speechModelMissing(let repo): return "asr:\(repo)"
        case .cleanupModelMissing(let repo): return "llm:\(repo)"
        }
    }
}

@MainActor
final class ReadinessMonitor: ObservableObject {
    @Published private(set) var issues: [ReadinessIssue] = []

    private let mlxModelManager: MLXModelManager
    private let customLLMManager: CustomLLMModelManager

    init(mlxModelManager: MLXModelManager, customLLMManager: CustomLLMModelManager) {
        self.mlxModelManager = mlxModelManager
        self.customLLMManager = customLLMManager
    }

    func refresh() {
        // Filled in with the home page.
    }
}
