import SwiftUI

struct SettingsShortcutRows: View {
    @AppStorage(AppPreferenceKey.hotkeyDistinguishModifierSides) private var distinguishSides = HotkeyPreference.defaultDistinguishModifierSides
    @State private var bindings = HotkeyPreference.loadTranscriptionBindings()
    @State private var isRecording = false
    @State private var pendingHotkey: HotkeyPreference.Hotkey?
    @State private var message: String?

    private var firstBinding: HotkeyPreference.HotkeyBinding {
        bindings.first ?? .init(hotkey: HotkeyPreference.load(), behavior: .tap)
    }

    private var behavior: Binding<HotkeyPreference.TriggerBehavior> {
        Binding(get: { firstBinding.behavior }, set: { value in
            save { $0.behavior = value }
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    Text(AppLocalization.localizedString("Shortcut")).fixedSize()
                    Spacer(minLength: 12)
                    shortcutControls
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(AppLocalization.localizedString("Shortcut"))
                    HStack {
                        Spacer(minLength: 0)
                        shortcutControls
                    }
                }
            }
            if let message {
                Text(message).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background {
            HotkeyRecorderView(isRecording: $isRecording, onCapture: { hotkey in
                guard HotkeyPreference.isAllowedGlobalShortcut(hotkey) else {
                    message = AppLocalization.localizedString("Keyboard shortcuts must include at least one modifier key.")
                    return
                }
                pendingHotkey = hotkey
                message = nil
            }, onCancelCapture: stopRecording, onRecorderMessageChange: { key in
                DispatchQueue.main.async { message = key.map { AppLocalization.localizedString($0) } }
            })
            .frame(width: 0, height: 0)
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
            bindings = HotkeyPreference.loadTranscriptionBindings()
        }
        .onDisappear(perform: stopRecording)

        PanelRow(title: AppLocalization.localizedString("Trigger behavior")) {
            Picker(AppLocalization.localizedString("Trigger behavior"), selection: behavior) {
                Text(AppLocalization.localizedString("Hold to talk")).tag(HotkeyPreference.TriggerBehavior.longPress)
                Text(AppLocalization.localizedString("Press to toggle")).tag(HotkeyPreference.TriggerBehavior.tap)
                if firstBinding.behavior == .doubleTap {
                    Text(HotkeyPreference.TriggerBehavior.doubleTap.title).tag(HotkeyPreference.TriggerBehavior.doubleTap)
                }
            }
            .labelsHidden().pickerStyle(.segmented).fixedSize()
        }
    }

    private var shortcutControls: some View {
        HStack(spacing: 8) {
            SettingsShortcutCaptureField(
                title: LocalizedStringKey(AppLocalization.localizedString("Shortcut")),
                hotkey: pendingHotkey ?? firstBinding.hotkey,
                isRecording: isRecording,
                isPendingConfirmation: pendingHotkey != nil,
                distinguishModifierSides: distinguishSides,
                showsTitle: false,
                controlWidth: 220,
                onFocus: { isRecording = true },
                onReset: reset,
                onCancelPending: stopRecording,
                onConfirmPending: confirm)
            Button(AppLocalization.localizedString("Restore default"), action: reset)
                .fixedSize()
        }
    }

    private func save(_ mutate: (inout HotkeyPreference.HotkeyBinding) -> Void) {
        var next = HotkeyPreference.loadTranscriptionBindings()
        if next.isEmpty { next = [firstBinding] }
        mutate(&next[0])
        HotkeyPreference.saveTranscriptionBindings(next)
        UserDefaults.standard.set(HotkeyPreference.Preset.custom.rawValue, forKey: AppPreferenceKey.hotkeyPreset)
        bindings = HotkeyPreference.loadTranscriptionBindings()
        stopRecording()
    }

    private func reset() {
        save {
            $0.hotkey = .init(keyCode: HotkeyPreference.defaultKeyCode,
                             modifiers: HotkeyPreference.defaultModifiers, sidedModifiers: [])
            $0.behavior = HotkeyPreference.TriggerBehavior(HotkeyPreference.defaultTriggerMode)
        }
    }

    private func confirm() {
        guard let pendingHotkey else { return }
        save { $0.hotkey = pendingHotkey }
    }

    private func stopRecording() {
        isRecording = false
        pendingHotkey = nil
        message = nil
    }
}
