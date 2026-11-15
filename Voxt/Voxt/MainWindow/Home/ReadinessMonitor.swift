// ReadinessMonitor.swift
// What still stands between the user and a working dictation, most important first.

import SwiftUI
import Combine
import AVFoundation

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
    private var observers: Set<AnyCancellable> = []

    init(mlxModelManager: MLXModelManager, customLLMManager: CustomLLMModelManager) {
        self.mlxModelManager = mlxModelManager
        self.customLLMManager = customLLMManager

        let changes: [AnyPublisher<Void, Never>] = [
            mlxModelManager.$installationRevision.map { _ in () }.eraseToAnyPublisher(),
            mlxModelManager.$activeDownloadRepos.map { _ in () }.eraseToAnyPublisher(),
            customLLMManager.$installationRevision.map { _ in () }.eraseToAnyPublisher(),
            customLLMManager.$activeDownloadRepos.map { _ in () }.eraseToAnyPublisher(),
            NotificationCenter.default.publisher(for: .voxtFeatureSettingsDidChange).map { _ in () }.eraseToAnyPublisher(),
        ]
        Publishers.MergeMany(changes)
            .debounce(for: .milliseconds(100), scheduler: RunLoop.main)
            .sink { [weak self] in self?.refresh() }
            .store(in: &observers)
    }

    /// The speech model the dictation hotkey uses.
    var speechModelRepo: String {
        if case .mlx(let repo) = FeatureSettingsStore.load().transcription.asrSelectionID.asrSelection {
            return repo
        }
        return VoxtFastProfile.asrModelRepo
    }

    func refresh() {
        var found: [ReadinessIssue] = []
        if !SettingsPermissionGrantResolver.isGranted(.microphone) {
            found.append(.microphonePermission)
        }
        if !SettingsPermissionGrantResolver.isGranted(.accessibility) {
            found.append(.accessibilityPermission)
        }
        // A model whose first disk scan is still running counts as present; the scan
        // bumps `installationRevision`, which refreshes again.
        let asrRepo = speechModelRepo
        if !mlxModelManager.isModelDownloaded(repo: asrRepo),
           !mlxModelManager.isCheckingInstallation(repo: asrRepo) {
            found.append(.speechModelMissing(repo: asrRepo))
        }
        let llmRepo = VoxtFastProfile.llmModelRepo
        if FeatureSettingsStore.load().transcription.llmEnabled,
           !customLLMManager.isModelDownloaded(repo: llmRepo),
           !customLLMManager.isCheckingInstallation(repo: llmRepo) {
            found.append(.cleanupModelMissing(repo: llmRepo))
        }
        if found != issues {
            issues = found
        }
    }

    /// Asks for a missing permission: the system prompt the first time, System Settings after that.
    func requestPermission(_ kind: SettingsPermissionKind) {
        switch kind {
        case .microphone where AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined:
            Task {
                _ = await AVCaptureDevice.requestAccess(for: .audio)
                refresh()
            }
        case .accessibility:
            if !AccessibilityPermissionManager.request(prompt: true) {
                PermissionGuidance.openSettings(for: kind)
            }
        default:
            PermissionGuidance.openSettings(for: kind)
        }
    }

    func turnOffCleanup() {
        FeatureSettingsStore.update { $0.transcription.llmEnabled = false }
        refresh()
    }
}
