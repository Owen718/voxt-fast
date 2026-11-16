import SwiftUI
import AppKit
import AVFoundation

struct PermissionsSection: View {
    let model: MainWindowModel
    @State private var microphoneGranted = SettingsPermissionGrantResolver.isGranted(.microphone)
    @State private var accessibilityGranted = SettingsPermissionGrantResolver.isGranted(.accessibility)
    @State private var requestingMicrophone = false

    var body: some View {
        PanelSection(title: AppLocalization.localizedString("Permissions")) {
            permissionRow(.microphone, title: AppLocalization.localizedString("Microphone"), granted: microphoneGranted)
            permissionRow(.accessibility, title: AppLocalization.localizedString("Accessibility"),
                          detail: AppLocalization.localizedString("Allows Voxt to insert text into other apps."), granted: accessibilityGranted)
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in refresh() }
    }

    private func permissionRow(_ kind: SettingsPermissionKind, title: String, detail: String? = nil, granted: Bool) -> some View {
        PanelRow(title: title, detail: detail) {
            Label(AppLocalization.localizedString(granted ? "Enabled" : "Not enabled"),
                  systemImage: granted ? "checkmark.circle.fill" : "exclamationmark.circle")
                .font(.caption)
                .foregroundStyle(granted ? Color.green : Color.secondary)
                .fixedSize()
            Button(AppLocalization.localizedString(granted ? "Open System Settings" : "Enable")) {
                if granted { PermissionGuidance.openSettings(for: kind) } else { request(kind) }
            }
            .disabled(kind == .microphone && requestingMicrophone)
        }
    }

    private func request(_ kind: SettingsPermissionKind) {
        switch kind {
        case .microphone:
            if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
                requestingMicrophone = true
                Task { @MainActor in
                    _ = await AVCaptureDevice.requestAccess(for: .audio)
                    requestingMicrophone = false
                    refresh()
                }
            } else {
                PermissionGuidance.openSettings(for: kind)
            }
        case .accessibility:
            if !AccessibilityPermissionManager.request(prompt: true) {
                PermissionGuidance.openSettings(for: kind)
            }
            refresh()
        default: break
        }
    }

    private func refresh() {
        microphoneGranted = SettingsPermissionGrantResolver.isGranted(.microphone)
        accessibilityGranted = SettingsPermissionGrantResolver.isGranted(.accessibility)
        model.readiness.refresh()
    }
}
