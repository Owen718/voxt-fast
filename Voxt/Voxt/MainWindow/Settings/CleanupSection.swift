import SwiftUI

struct CleanupSection: View {
    @State private var settings = FeatureSettings.placeholder
    @State private var editingCustom = false
    @State private var customPrompt = ""
    @State private var pendingPreset: FeaturePromptPreset?

    private var enabled: Binding<Bool> {
        Binding(get: { settings.transcription.llmEnabled }, set: { value in
            FeatureSettingsStore.update { $0.transcription.llmEnabled = value }
            settings = FeatureSettingsStore.load()
        })
    }

    private var selectedPresetID: String {
        editingCustom ? FeaturePromptPresetCatalog.customPresetID
            : settings.transcription.promptPresetID ?? FeaturePromptPresetCatalog.customPresetID
    }

    private var presets: [FeaturePromptPreset] {
        let order = ["light", "precise", "structured"]
        return FeaturePromptPresetCatalog.presets(for: .enhancement).sorted {
            (order.firstIndex(of: $0.id) ?? order.count) < (order.firstIndex(of: $1.id) ?? order.count)
        }
    }

    var body: some View {
        PanelSection(title: AppLocalization.localizedString("Text Cleanup")) {
            SettingsToggleRow(
                title: AppLocalization.localizedString("Clean up text after dictation"),
                detail: AppLocalization.localizedString("Local Qwen3.5-4B removes fillers and adds punctuation. Your text stays on this Mac."),
                isOn: enabled)
            ForEach(presets) { preset in
                SettingsRadioLabel(
                    title: preset.id == "light" ? AppLocalization.format("%@ (Recommended)", preset.title) : preset.title,
                    detail: presetDescription(preset.id),
                    selected: selectedPresetID == preset.id,
                    action: { select(preset) })
                    .padding(.horizontal, 12).padding(.vertical, 9)
            }
            SettingsRadioLabel(title: AppLocalization.localizedString("Custom"),
                               detail: AppLocalization.localizedString("Write your own instructions for text cleanup."),
                               selected: selectedPresetID == FeaturePromptPresetCatalog.customPresetID) {
                guard !editingCustom else { return }
                customPrompt = settings.transcription.prompt
                editingCustom = true
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            if selectedPresetID == FeaturePromptPresetCatalog.customPresetID {
                VStack(alignment: .leading, spacing: 10) {
                    TextField(AppLocalization.localizedString("Cleanup instructions"), text: promptBinding, axis: .vertical)
                        .lineLimit(4...8)
                        .textFieldStyle(.roundedBorder)
                    if customPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(AppLocalization.localizedString("Enter cleanup instructions. Empty text is not saved; your previous prompt stays in use."))
                            .font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button(AppLocalization.localizedString("Restore Light Cleanup")) {
                        if let preset = presets.first(where: { $0.id == "light" }) { select(preset) }
                    }
                    .disabled(!presets.contains(where: { $0.id == "light" }))
                }
                .padding(12)
            }
        }
        .confirmationDialog(AppLocalization.localizedString("Replace custom cleanup instructions?"), isPresented:
            Binding(get: { pendingPreset != nil }, set: { if !$0 { pendingPreset = nil } }),
            titleVisibility: .visible) {
                if let preset = pendingPreset {
                    Button(AppLocalization.localizedString("Replace Instructions"), role: .destructive) {
                        apply(preset)
                    }
                }
                Button(AppLocalization.localizedString("Cancel"), role: .cancel) { pendingPreset = nil }
            } message: {
                Text(AppLocalization.localizedString("Your custom instructions will be replaced by the preset. This cannot be undone."))
            }
        .onAppear {
            settings = FeatureSettingsStore.load()
            customPrompt = settings.transcription.prompt
        }
        .onReceive(NotificationCenter.default.publisher(for: .voxtFeatureSettingsDidChange)) { _ in
            let updated = FeatureSettingsStore.load()
            if updated.transcription.prompt != settings.transcription.prompt
                || updated.transcription.promptPresetID != settings.transcription.promptPresetID {
                editingCustom = false
                customPrompt = updated.transcription.prompt
            }
            settings = updated
        }
    }

    private var promptBinding: Binding<String> {
        Binding(get: { customPrompt }, set: { text in
            customPrompt = text
            editingCustom = true
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            FeatureSettingsStore.saveTranscriptionPrompt(text, presetID: FeaturePromptPresetCatalog.customPresetID)
            settings = FeatureSettingsStore.load()
            customPrompt = text
            editingCustom = true
        })
    }

    private func select(_ preset: FeaturePromptPreset) {
        let current = FeatureSettingsStore.load().transcription.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let languages: [AppInterfaceLanguage] = [.english, .chineseSimplified, .japanese]
        let matchesPreset = languages.contains { language in
            FeaturePromptPresetCatalog.presets(for: .enhancement, language: language).contains {
                $0.prompt.trimmingCharacters(in: .whitespacesAndNewlines) == current
            }
        }
        if !current.isEmpty && !matchesPreset {
            pendingPreset = preset
        } else {
            apply(preset)
        }
    }

    private func apply(_ preset: FeaturePromptPreset) {
        pendingPreset = nil
        editingCustom = false
        FeatureSettingsStore.saveTranscriptionPrompt(preset.prompt, presetID: preset.id)
        settings = FeatureSettingsStore.load()
        customPrompt = settings.transcription.prompt
    }

    private func presetDescription(_ id: String) -> String {
        switch id {
        case "light": return AppLocalization.localizedString("Remove fillers while keeping your own words.")
        case "precise": return AppLocalization.localizedString("Polish wording and punctuation without changing meaning.")
        case "structured": return AppLocalization.localizedString("Organize your thoughts into clear paragraphs and lists.")
        default: return AppLocalization.localizedString("Write your own instructions for text cleanup.")
        }
    }
}
