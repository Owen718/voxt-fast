import SwiftUI

struct DictationSection: View {
    @AppStorage(AppPreferenceKey.userMainLanguageCodes) private var languageCodes = UserMainLanguageOption.defaultStoredSelectionValue
    @AppStorage(AppPreferenceKey.interactionSoundsEnabled) private var soundsEnabled = true
    @AppStorage(AppPreferenceKey.interactionSoundPreset) private var soundPreset = InteractionSoundPreset.soft.rawValue
    @AppStorage(AppPreferenceKey.overlayPosition) private var overlayPosition = OverlayPosition.bottom.rawValue
    @State private var showingLanguages = false
    @State private var soundPlayer = InteractionSoundPlayer()

    private var selectedLanguages: [String] {
        UserMainLanguageOption.storedSelection(from: languageCodes)
    }

    private var primaryLanguage: Binding<String> {
        Binding(get: { selectedLanguages.first ?? UserMainLanguageOption.fallbackCode }, set: { code in
            saveLanguages([code] + selectedLanguages.filter { $0 != code })
        })
    }

    var body: some View {
        PanelSection(title: AppLocalization.localizedString("Dictation")) {
            SettingsShortcutRows()
            PanelRow(title: AppLocalization.localizedString("Recognition language")) {
                Menu {
                    Picker(AppLocalization.localizedString("Recognition language"), selection: primaryLanguage) {
                        ForEach(languageOptions) { option in
                            Text(option.title()).tag(option.code)
                        }
                    }
                    .pickerStyle(.inline)
                    Divider()
                    Button(AppLocalization.localizedString("Other languages…")) { showingLanguages = true }
                } label: {
                    Text(UserMainLanguageOption.option(for: primaryLanguage.wrappedValue)?.title()
                         ?? AppLocalization.localizedString("English"))
                }
                .frame(width: 230)
                .accessibilityLabel(AppLocalization.localizedString("Recognition language"))
            }
            SettingsMicrophoneRows()
            SettingsToggleRow(title: AppLocalization.localizedString("Interaction Sounds"), isOn:
                SettingsStoredBinding.bool($soundsEnabled, key: AppPreferenceKey.interactionSoundsEnabled))
            if soundsEnabled {
                PanelRow(title: AppLocalization.localizedString("Sound")) {
                    Picker(AppLocalization.localizedString("Sound"), selection:
                        SettingsStoredBinding.string($soundPreset, key: AppPreferenceKey.interactionSoundPreset)) {
                        ForEach(InteractionSoundPreset.allCases) { preset in
                            Text(preset.title).tag(preset.rawValue)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 150)
                    Button {
                        soundPlayer.playPreview(preset: InteractionSoundPreset(rawValue: soundPreset) ?? .soft)
                    } label: {
                        Image(systemName: "play.fill")
                    }
                    .help(AppLocalization.localizedString("Preview sound"))
                    .accessibilityLabel(AppLocalization.localizedString("Preview sound"))
                }
            }
            PanelRow(title: AppLocalization.localizedString("Overlay position")) {
                Picker(AppLocalization.localizedString("Overlay position"), selection:
                    SettingsStoredBinding.string($overlayPosition, key: AppPreferenceKey.overlayPosition) {
                        NotificationCenter.default.post(name: .voxtOverlayAppearanceDidChange, object: nil)
                    }) {
                    Text(AppLocalization.localizedString("Screen top")).tag(OverlayPosition.top.rawValue)
                    Text(AppLocalization.localizedString("Screen bottom")).tag(OverlayPosition.bottom.rawValue)
                }
                .labelsHidden().pickerStyle(.segmented).fixedSize()
            }
        }
        .sheet(isPresented: $showingLanguages) {
            UserMainLanguageSelectionSheet(selectedCodes: selectedLanguages,
                                           localeIdentifier: AppLocalization.language.localeIdentifier,
                                           onSave: saveLanguages)
        }
        .onDisappear { soundPlayer.reset() }
    }

    private var languageOptions: [UserMainLanguageOption] {
        var codes = ["en", "zh-hans", "ja"]
        codes.append(contentsOf: selectedLanguages.filter { !codes.contains($0) })
        return codes.compactMap { UserMainLanguageOption.option(for: $0) }
    }

    private func saveLanguages(_ codes: [String]) {
        UserDefaults.standard.set(UserMainLanguageOption.storageValue(for: codes), forKey: AppPreferenceKey.userMainLanguageCodes)
        languageCodes = UserMainLanguageOption.storageValue(for: UserMainLanguageOption.storedSelection(
            from: UserDefaults.standard.string(forKey: AppPreferenceKey.userMainLanguageCodes)))
    }
}
