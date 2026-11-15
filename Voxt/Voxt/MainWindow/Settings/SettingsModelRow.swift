import SwiftUI

enum SettingsModelStatus: Equatable {
    case checking
    case available
    case downloading(Double)
    case paused(Double)
    case installed
    case loading
    case failed(String)

    init(_ state: MLXModelManager.ModelState) {
        switch state {
        case .notDownloaded: self = .available
        case .downloading(let progress, _, _, _, _, _): self = .downloading(progress)
        case .paused(let progress, _, _, _, _, _): self = .paused(progress)
        case .downloaded, .ready: self = .installed
        case .loading: self = .loading
        case .error(let message): self = .failed(message)
        }
    }

    init(_ state: CustomLLMModelManager.ModelState) {
        switch state {
        case .notDownloaded: self = .available
        case .downloading(let progress, _, _, _, _, _): self = .downloading(progress)
        case .paused(let progress, _, _, _, _, _): self = .paused(progress)
        case .downloaded: self = .installed
        case .error(let message): self = .failed(message)
        }
    }
}

struct SettingsModelRow: View {
    let title: String
    let detail: String
    let status: SettingsModelStatus
    let selected: Bool
    let inUse: Bool
    var busy = false
    var select: (() -> Void)? = nil
    let download: () -> Void
    let cancel: () -> Void
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                if let select {
                    SettingsRadioLabel(title: title, detail: detail, selected: selected, action: select)
                        .disabled(busy)
                } else {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                        Text(detail).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                actions.fixedSize(horizontal: true, vertical: false)
            }
            if case .failed(let message) = status {
                Text(AppLocalization.format("Model error: %@", message))
                    .font(.caption).foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
    }

    @ViewBuilder private var actions: some View {
        if busy {
            ProgressView().controlSize(.small)
                .accessibilityLabel(AppLocalization.localizedString("Updating model"))
        } else {
            switch status {
            case .checking, .loading:
                ProgressView().controlSize(.small)
                    .accessibilityLabel(AppLocalization.localizedString("Loading"))
            case .available, .failed:
                Button(AppLocalization.localizedString("Download"), action: download)
            case .downloading(let progress):
                HStack(spacing: 8) {
                    VStack(spacing: 3) {
                        ProgressView(value: min(1, max(0, progress)))
                            .frame(width: 70)
                        Text(min(1, max(0, progress)), format: .percent.precision(.fractionLength(0)))
                            .font(.caption2).foregroundStyle(.secondary).monospacedDigit()
                    }
                    Button(AppLocalization.localizedString("Cancel"), action: cancel)
                }
            case .paused:
                VStack(alignment: .trailing, spacing: 3) {
                    Button(AppLocalization.localizedString("Resume"), action: download)
                    Text(AppLocalization.localizedString("Paused")).font(.caption2).foregroundStyle(.secondary)
                }
            case .installed:
                HStack(spacing: 8) {
                    if inUse {
                        Text(AppLocalization.localizedString("In use")).font(.caption).foregroundStyle(.secondary)
                    }
                    Button(AppLocalization.localizedString("Delete"), role: .destructive, action: delete)
                        .disabled(inUse)
                }
            }
        }
    }
}
