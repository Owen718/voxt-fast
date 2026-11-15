// ModelDownloadPhase.swift
// The part of a model manager's state the home page shows: idle, downloading, paused or failed.

import Foundation

enum ModelDownloadPhase: Equatable {
    case idle
    /// `nil` until the first progress sample arrives.
    case downloading(Double?)
    case paused
    case failed(String)

    var isDownloading: Bool {
        if case .downloading = self { return true }
        return false
    }

    @MainActor
    static func speechModel(_ repo: String, in manager: MLXModelManager) -> Self {
        switch manager.state(for: repo) {
        case .downloading(let progress, _, _, _, _, _): return .downloading(progress)
        case .paused: return .paused
        case .error(let message): return .failed(message)
        default: return manager.isDownloading(repo: repo) ? .downloading(nil) : .idle
        }
    }

    @MainActor
    static func cleanupModel(_ repo: String, in manager: CustomLLMModelManager) -> Self {
        switch manager.state(for: repo) {
        case .downloading(let progress, _, _, _, _, _): return .downloading(progress)
        case .paused: return .paused
        case .error(let message): return .failed(message)
        default: return manager.isDownloading(repo: repo) ? .downloading(nil) : .idle
        }
    }
}
