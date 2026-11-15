import SwiftUI

enum SettingsStoredBinding {
    static func bool(_ storage: Binding<Bool>, key: String, didSave: @escaping () -> Void = {}) -> Binding<Bool> {
        Binding(get: { storage.wrappedValue }, set: { value in
            UserDefaults.standard.set(value, forKey: key)
            storage.wrappedValue = UserDefaults.standard.bool(forKey: key)
            didSave()
        })
    }

    static func string(_ storage: Binding<String>, key: String, didSave: @escaping () -> Void = {}) -> Binding<String> {
        Binding(get: { storage.wrappedValue }, set: { value in
            UserDefaults.standard.set(value, forKey: key)
            storage.wrappedValue = UserDefaults.standard.string(forKey: key) ?? value
            didSave()
        })
    }
}

struct SettingsToggleRow: View {
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        PanelRow(title: title, detail: detail) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }
}

struct SettingsRadioLabel: View {
    let title: String
    let detail: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                    .font(.system(size: 15))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).foregroundStyle(.primary)
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(AppLocalization.localizedString(selected ? "Selected" : "Not selected"))
    }
}
