import SwiftUI
import AppKit

struct SettingsMicrophoneRows: View {
    @AppStorage(AppDelegate.useBluetoothMicForDictationKey) private var useBluetoothMicrophone = false
    @State private var devices: [AudioInputDevice] = []
    @State private var microphone = MicrophoneResolvedState.empty

    private var selection: Binding<String> {
        Binding(get: { microphone.autoSwitchEnabled ? "automatic" : microphone.activeUID ?? "automatic" }, set: { value in
            _ = MicrophonePreferenceManager.setAutoSwitchEnabled(value == "automatic", availableDevices: devices)
            if value != "automatic" {
                _ = MicrophonePreferenceManager.setFocusedDevice(uid: value, availableDevices: devices)
            }
            refresh()
            NotificationCenter.default.post(name: .voxtSelectedInputDeviceDidChange, object: nil)
        })
    }

    private var preferBuiltIn: Binding<Bool> {
        Binding(get: { !useBluetoothMicrophone }, set: { preferBuiltIn in
            UserDefaults.standard.set(!preferBuiltIn, forKey: AppDelegate.useBluetoothMicForDictationKey)
            useBluetoothMicrophone = UserDefaults.standard.bool(forKey: AppDelegate.useBluetoothMicForDictationKey)
            NotificationCenter.default.post(name: .voxtSelectedInputDeviceDidChange, object: nil)
        })
    }

    var body: some View {
        PanelRow(title: AppLocalization.localizedString("Microphone"), detail: microphoneDetail) {
            Picker(AppLocalization.localizedString("Microphone"), selection: selection) {
                Text(AppLocalization.localizedString("Automatic")).tag("automatic")
                ForEach(devices, id: \.uid) { device in
                    Text(device.name).tag(device.uid)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 230)
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: .voxtAudioInputDevicesDidChange)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .voxtSelectedInputDeviceDidChange)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in refresh() }

        SettingsToggleRow(
            title: AppLocalization.localizedString("Use built-in mic with Bluetooth headphones"),
            detail: AppLocalization.localizedString("Recording with a Bluetooth headset switches it to lower-quality call audio."),
            isOn: preferBuiltIn)
    }

    private var microphoneDetail: String? {
        if devices.isEmpty { return AppLocalization.localizedString("No microphones connected") }
        if microphone.autoSwitchEnabled, let device = microphone.activeDevice {
            return AppLocalization.format("Currently using %@", device.name)
        }
        return nil
    }

    private func refresh() {
        devices = AudioInputDeviceManager.availableInputDevices()
        microphone = MicrophonePreferenceManager.syncState(availableDevices: devices)
    }
}
