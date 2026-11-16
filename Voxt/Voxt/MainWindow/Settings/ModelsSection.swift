import SwiftUI

struct ModelsSection: View {
    @ObservedObject var mlxManager: MLXModelManager
    @ObservedObject var llmManager: CustomLLMModelManager
    @State private var settings = FeatureSettings.placeholder
    @State private var statuses: [String: SettingsModelStatus] = [:]
    @State private var busyRepos: Set<String> = []
    @State private var pendingDeletion: String?
    @State private var deletionError: String?

    private var asrRepos: [String] {
        VoxtFastProfile.asrModelRepos.sorted {
            if $0 == VoxtFastProfile.asrModelRepo { return true }
            if $1 == VoxtFastProfile.asrModelRepo { return false }
            return $0 < $1
        }
    }

    private var downloading: Bool {
        !mlxManager.activeDownloadRepos.isEmpty || !llmManager.activeDownloadRepos.isEmpty
    }

    var body: some View {
        PanelSection(title: AppLocalization.localizedString("On-device Models"),
                     footer: AppLocalization.localizedString("Models stay on this Mac. Download once, then use them offline.")) {
            ForEach(asrRepos, id: \.self) { repo in
                SettingsModelRow(title: asrTitle(repo), detail: asrDetail(repo),
                                 status: statuses[repo] ?? .checking,
                                 selected: settings.transcription.asrSelectionID == .mlx(repo),
                                 inUse: isInUse(repo), busy: busyRepos.contains(repo),
                                 select: { selectASR(repo) },
                                 download: { download(repo) }, cancel: { cancel(repo) },
                                 delete: { pendingDeletion = repo })
            }
            SettingsModelRow(title: AppLocalization.localizedString("Qwen3.5-4B"),
                             detail: AppLocalization.format("Text Cleanup · %@", localizedSize(llmManager.remoteSizeText(repo: VoxtFastProfile.llmModelRepo))),
                             status: statuses[VoxtFastProfile.llmModelRepo] ?? .checking,
                             selected: false, inUse: isInUse(VoxtFastProfile.llmModelRepo),
                             busy: busyRepos.contains(VoxtFastProfile.llmModelRepo),
                             download: { download(VoxtFastProfile.llmModelRepo) },
                             cancel: { cancel(VoxtFastProfile.llmModelRepo) },
                             delete: { pendingDeletion = VoxtFastProfile.llmModelRepo })
        }
        .onAppear {
            settings = FeatureSettingsStore.load()
            refresh()
        }
        .onReceive(mlxManager.$installationRevision) { _ in refresh() }
        .onReceive(llmManager.$installationRevision) { _ in refresh() }
        .onChange(of: mlxManager.state) { _, _ in refresh() }
        .onChange(of: llmManager.state) { _, _ in refresh() }
        .onChange(of: mlxManager.activeDownloadRepos) { _, _ in refresh() }
        .onChange(of: llmManager.activeDownloadRepos) { _, _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .voxtFeatureSettingsDidChange)) { _ in
            settings = FeatureSettingsStore.load()
        }
        .task(id: downloading) {
            guard downloading else { return }
            while !Task.isCancelled {
                refresh()
                do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
            }
        }
        .confirmationDialog(AppLocalization.localizedString("Delete downloaded model?"), isPresented: Binding(
            get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } })) {
            if let repo = pendingDeletion {
                Button(AppLocalization.localizedString("Delete"), role: .destructive) { delete(repo) }
            }
            Button(AppLocalization.localizedString("Cancel"), role: .cancel) { pendingDeletion = nil }
        } message: {
            Text(AppLocalization.localizedString("You can download it again whenever you need it."))
        }
        .alert(AppLocalization.localizedString("Unable to delete model"), isPresented: Binding(
            get: { deletionError != nil }, set: { if !$0 { deletionError = nil } })) {
            Button(AppLocalization.localizedString("OK")) { deletionError = nil }
        } message: {
            Text(deletionError ?? "")
        }
    }

    private func refresh() {
        for repo in asrRepos { statuses[repo] = SettingsModelStatus(mlxManager.state(for: repo)) }
        statuses[VoxtFastProfile.llmModelRepo] = SettingsModelStatus(llmManager.state(for: VoxtFastProfile.llmModelRepo))
    }

    private func isInUse(_ repo: String) -> Bool {
        if repo == VoxtFastProfile.llmModelRepo {
            return settings.transcription.llmEnabled || llmManager.hasActiveInference
        }
        if mlxManager.hasActiveUse { return true }
        return [settings.transcription.asrSelectionID, settings.translation.asrSelectionID,
                settings.rewrite.asrSelectionID].contains(.mlx(repo))
    }

    private func selectASR(_ repo: String) {
        guard !busyRepos.contains(repo) else { return }
        FeatureSettingsStore.update {
            $0.transcription.asrSelectionID = .mlx(repo)
            $0.translation.asrSelectionID = .mlx(repo)
            $0.rewrite.asrSelectionID = .mlx(repo)
        }
        settings = FeatureSettingsStore.load()
        refresh()
    }

    private func download(_ repo: String) {
        Task { @MainActor in
            if repo == VoxtFastProfile.llmModelRepo {
                await llmManager.downloadModel(repo: repo)
            } else {
                await mlxManager.downloadModel(repo: repo)
            }
            refresh()
        }
    }

    private func cancel(_ repo: String) {
        if repo == VoxtFastProfile.llmModelRepo {
            llmManager.cancelDownload(repo: repo)
        } else {
            mlxManager.cancelDownload(repo: repo)
        }
        refresh()
    }

    private func delete(_ repo: String) {
        pendingDeletion = nil
        settings = FeatureSettingsStore.load()
        guard !isInUse(repo), !busyRepos.contains(repo) else { return }
        busyRepos.insert(repo)
        Task { @MainActor in
            let result: Result<Void, Error>
            if repo == VoxtFastProfile.llmModelRepo {
                result = await llmManager.deleteModel(repo: repo)
            } else {
                result = await mlxManager.deleteModel(repo: repo)
            }
            if case .failure(let error) = result { deletionError = error.localizedDescription }
            busyRepos.remove(repo)
            refresh()
        }
    }

    private func asrTitle(_ repo: String) -> String {
        repo == VoxtFastProfile.asrModelRepo
            ? AppLocalization.localizedString("Qwen3-ASR 1.7B (Recommended)")
            : AppLocalization.localizedString("Qwen3-ASR 0.6B")
    }

    private func asrDetail(_ repo: String) -> String {
        AppLocalization.format(repo == VoxtFastProfile.asrModelRepo
                               ? "Speech recognition · More accurate · %@"
                               : "Speech recognition · Faster, less memory · %@",
                               localizedSize(mlxManager.remoteSizeText(repo: repo)))
    }

    private func localizedSize(_ size: String) -> String {
        size == "Unknown" ? AppLocalization.localizedString("Unknown") : size
    }
}
