// ReadinessStatusBar.swift
// First line of the home page: "ready", or the most important problem with the one button that fixes it.

import SwiftUI

struct ReadinessStatusBar: View {
    @ObservedObject var readiness: ReadinessMonitor
    @ObservedObject var mlxModelManager: MLXModelManager
    @ObservedObject var customLLMManager: CustomLLMModelManager

    private var issue: ReadinessIssue? { readiness.issues.first }

    var body: some View {
        // Side by side when it fits; otherwise the buttons go under the text.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                icon
                message
                Spacer(minLength: 12)
                actions
            }
            HStack(alignment: .top, spacing: 12) {
                icon
                VStack(alignment: .leading, spacing: 10) {
                    message
                    actions
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 10).fill(issue == nil ? Color(nsColor: .controlBackgroundColor) : Color.orange.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(issue == nil ? Color.primary.opacity(0.08) : Color.orange.opacity(0.3)))
    }

    private var icon: some View {
        Image(systemName: iconName)
            .font(.system(size: 20))
            .foregroundStyle(issue == nil ? Color.green : Color.orange)
    }

    private var iconName: String {
        switch (issue, phase) {
        case (nil, _): return "checkmark.circle.fill"
        case (_, .downloading), (_, .paused): return "arrow.down.circle.fill"
        default: return "exclamationmark.triangle.fill"
        }
    }

    private var message: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(title).font(.headline)
                if readiness.issues.count > 1 {
                    Text(AppLocalization.format("%d more to fix", readiness.issues.count - 1))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Text(detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .help(failureReason ?? "")
    }

    @ViewBuilder
    private var actions: some View {
        switch issue {
        case nil:
            EmptyView()
        case .microphonePermission:
            Button(AppLocalization.localizedString("Turn On Microphone")) { readiness.requestPermission(.microphone) }
                .buttonStyle(.borderedProminent)
        case .accessibilityPermission:
            Button(AppLocalization.localizedString("Turn On Accessibility")) { readiness.requestPermission(.accessibility) }
                .buttonStyle(.borderedProminent)
        case .speechModelMissing(let repo):
            ModelDownloadActions(
                phase: { .speechModel(repo, in: mlxModelManager) },
                downloadTitle: Self.downloadTitle("Download (%@)", fallback: "Download", size: mlxModelManager.remoteSizeText(repo: repo)),
                download: { Task { await mlxModelManager.downloadModel(repo: repo) } },
                cancel: { mlxModelManager.cancelDownload(repo: repo) }
            )
        case .cleanupModelMissing(let repo):
            HStack(spacing: 8) {
                if phase == .idle || phase.isFailed {
                    Button(AppLocalization.localizedString("Turn Off Cleanup")) { readiness.turnOffCleanup() }
                }
                ModelDownloadActions(
                    phase: { .cleanupModel(repo, in: customLLMManager) },
                    downloadTitle: Self.downloadTitle("Download Cleanup Model (%@)", fallback: "Download Cleanup Model", size: customLLMManager.remoteSizeText(repo: repo)),
                    download: { Task { await customLLMManager.downloadModel(repo: repo) } },
                    cancel: { customLLMManager.cancelDownload(repo: repo) }
                )
            }
        }
    }

    private var phase: ModelDownloadPhase {
        switch issue {
        case .speechModelMissing(let repo): return .speechModel(repo, in: mlxModelManager)
        case .cleanupModelMissing(let repo): return .cleanupModel(repo, in: customLLMManager)
        default: return .idle
        }
    }

    private var title: String {
        let key: String
        switch (issue, phase) {
        case (nil, _): key = "Ready to dictate"
        case (.microphonePermission, _): key = "Microphone access is off"
        case (.accessibilityPermission, _): key = "Accessibility access is off"
        case (.speechModelMissing, .downloading): key = "Downloading the speech model…"
        case (.speechModelMissing, .paused): key = "Speech model download paused"
        case (.speechModelMissing, .failed): key = "Speech model download failed"
        case (.speechModelMissing, .idle): key = "Speech model not downloaded"
        case (.cleanupModelMissing, .downloading): key = "Downloading the cleanup model…"
        case (.cleanupModelMissing, .paused): key = "Cleanup model download paused"
        case (.cleanupModelMissing, .failed): key = "Cleanup model download failed"
        case (.cleanupModelMissing, .idle): key = "Cleanup model not downloaded"
        }
        return AppLocalization.localizedString(key)
    }

    private var detail: String {
        if phase.isFailed { return AppLocalization.localizedString("The download did not finish. Try again.") }
        switch issue {
        case nil: return AppLocalization.localizedString("Permissions and models are all set.")
        case .microphonePermission: return AppLocalization.localizedString("Voxt needs the microphone to hear you.")
        case .accessibilityPermission: return AppLocalization.localizedString("Used to insert text into other apps.")
        case .speechModelMissing: return AppLocalization.localizedString("Turns speech into text on this Mac. Works offline once downloaded.")
        case .cleanupModelMissing: return AppLocalization.localizedString("Text cleanup is on and needs this model.")
        }
    }

    /// The model manager's own error text, which is not localized; shown as a tooltip.
    private var failureReason: String? {
        if case .failed(let message) = phase { return message }
        return nil
    }

    /// "Download (2.0 GB)", or the plain title when the size is unknown.
    private static func downloadTitle(_ key: String, fallback: String, size: String) -> String {
        size == "Unknown" || size.isEmpty
            ? AppLocalization.localizedString(fallback)
            : AppLocalization.format(key, size)
    }
}

/// Download button, or progress and Cancel while a download runs.
private struct ModelDownloadActions: View {
    let phase: () -> ModelDownloadPhase
    let downloadTitle: String
    let download: () -> Void
    let cancel: () -> Void

    var body: some View {
        switch phase() {
        case .idle:
            Button(downloadTitle, action: download).buttonStyle(.borderedProminent)
        case .failed:
            Button(AppLocalization.localizedString("Try Again"), action: download).buttonStyle(.borderedProminent)
        case .paused:
            HStack(spacing: 8) {
                Button(AppLocalization.localizedString("Cancel"), action: cancel)
                Button(AppLocalization.localizedString("Resume"), action: download).buttonStyle(.borderedProminent)
            }
        case .downloading:
            // Progress of a model other than the manager's current one is not published, so poll it.
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                HStack(spacing: 8) {
                    if case .downloading(let progress?) = phase() {
                        ProgressView(value: min(max(progress, 0), 1)).frame(width: 120)
                        Text(progress, format: .percent.precision(.fractionLength(0)))
                            .font(.callout)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 34, alignment: .trailing)
                    } else {
                        ProgressView().controlSize(.small)
                    }
                    Button(AppLocalization.localizedString("Cancel"), action: cancel)
                }
            }
        }
    }
}
