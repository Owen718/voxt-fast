import SwiftUI
import AppKit

struct GeneralSection: View {
    @AppStorage(AppPreferenceKey.launchAtLogin) private var launchAtLogin = false
    @AppStorage(AppPreferenceKey.showInDock) private var showInDock = false
    @AppStorage(AppPreferenceKey.interfaceLanguage) private var interfaceLanguage = AppInterfaceLanguage.system.rawValue
    @AppStorage(AppPreferenceKey.autoCopyWhenNoFocusedInput) private var autoCopy = false
    @State private var loginError: String?

    var body: some View {
        PanelSection(title: AppLocalization.localizedString("General")) {
            SettingsToggleRow(title: AppLocalization.localizedString("Launch at Login"), detail: loginError, isOn: loginBinding)
            SettingsToggleRow(title: AppLocalization.localizedString("Show in Dock"), isOn:
                SettingsStoredBinding.bool($showInDock, key: AppPreferenceKey.showInDock) {
                    if let delegate = AppDelegate.shared {
                        delegate.synchronizeAppActivationPolicy()
                    } else {
                        AppBehaviorController.applyDockVisibility(showInDock: showInDock, mainWindowVisible: true)
                    }
                })
            PanelRow(title: AppLocalization.localizedString("Interface Language")) {
                Picker(AppLocalization.localizedString("Interface Language"), selection:
                    SettingsStoredBinding.string($interfaceLanguage, key: AppPreferenceKey.interfaceLanguage) {
                        NotificationCenter.default.post(name: .voxtInterfaceLanguageDidChange, object: nil)
                    }) {
                    ForEach(AppInterfaceLanguage.allCases) { language in
                        Text(language.title).tag(language.rawValue)
                    }
                }
                .labelsHidden().frame(width: 180)
            }
            SettingsToggleRow(title: AppLocalization.localizedString("Copy automatically when no text field is focused"), isOn:
                SettingsStoredBinding.bool($autoCopy, key: AppPreferenceKey.autoCopyWhenNoFocusedInput))
        }
        .onAppear(perform: refreshLoginState)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshLoginState()
        }
    }

    private var loginBinding: Binding<Bool> {
        Binding(get: { launchAtLogin }, set: { value in
            do {
                try AppBehaviorController.setLaunchAtLogin(value)
                loginError = nil
            } catch {
                loginError = AppLocalization.format("Unable to change login item: %@", error.localizedDescription)
            }
            refreshLoginState()
        })
    }

    private func refreshLoginState() {
        UserDefaults.standard.set(AppBehaviorController.launchAtLoginIsEnabled(), forKey: AppPreferenceKey.launchAtLogin)
        launchAtLogin = UserDefaults.standard.bool(forKey: AppPreferenceKey.launchAtLogin)
    }
}
