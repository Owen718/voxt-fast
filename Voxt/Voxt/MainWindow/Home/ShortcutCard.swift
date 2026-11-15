// ShortcutCard.swift
// The dictation shortcut drawn as keycaps, with one sentence on how to use it.

import SwiftUI

/// The first dictation hotkey binding, prepared for display.
struct DictationShortcut: Equatable {
    /// One label per key, e.g. ["Right ⌘"] or ["⌃", "⌥", "Space"].
    let keys: [String]
    let behavior: HotkeyPreference.TriggerBehavior

    static func current(defaults: UserDefaults = .standard) -> DictationShortcut {
        let distinguishSides = defaults.object(forKey: AppPreferenceKey.hotkeyDistinguishModifierSides) as? Bool
            ?? HotkeyPreference.defaultDistinguishModifierSides
        guard let binding = HotkeyPreference.loadTranscriptionBindings(defaults: defaults).first else {
            return DictationShortcut(keys: [], behavior: .longPress)
        }
        return DictationShortcut(
            keys: keyLabels(for: binding.hotkey, distinguishSides: distinguishSides),
            behavior: binding.behavior
        )
    }

    /// The keys as one phrase for running text, e.g. "Right ⌘" or "⌃ ⌥ Space".
    var phrase: String {
        keys.isEmpty ? AppLocalization.localizedString("Unassigned") : keys.joined(separator: " ")
    }

    var usage: String {
        switch behavior {
        case .longPress: return AppLocalization.localizedString("Hold to talk, release to finish.")
        case .tap: return AppLocalization.localizedString("Press once to start, press again to finish.")
        case .doubleTap: return AppLocalization.localizedString("Press twice quickly to start or finish.")
        }
    }

    private static func keyLabels(for hotkey: HotkeyPreference.Hotkey, distinguishSides: Bool) -> [String] {
        let sided = distinguishSides ? hotkey.sidedModifiers : []
        let modifiers: [(NSEvent.ModifierFlags, String, SidedModifierFlags, SidedModifierFlags)] = [
            (.control, "⌃", .leftControl, .rightControl),
            (.option, "⌥", .leftOption, .rightOption),
            (.shift, "⇧", .leftShift, .rightShift),
            (.command, "⌘", .leftCommand, .rightCommand),
        ]
        var labels = modifiers.compactMap { flag, symbol, left, right -> String? in
            guard hotkey.modifiers.contains(flag) else { return nil }
            switch (sided.contains(left), sided.contains(right)) {
            case (true, false): return "\(AppLocalization.localizedString("Left")) \(symbol)"
            case (false, true): return "\(AppLocalization.localizedString("Right")) \(symbol)"
            default: return symbol
            }
        }
        if hotkey.modifiers.contains(.function) {
            labels.append("fn")
        }
        if hotkey.isMouseButton || hotkey.keyCode != HotkeyPreference.modifierOnlyKeyCode {
            labels.append(HotkeyPreference.inputDisplayString(hotkey.input))
        }
        return labels
    }
}

struct ShortcutCard: View {
    let shortcut: DictationShortcut
    let change: () -> Void

    var body: some View {
        PanelSection(title: AppLocalization.localizedString("Dictation shortcut")) {
            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    if shortcut.keys.isEmpty {
                        Keycap(label: shortcut.phrase)
                    }
                    ForEach(shortcut.keys, id: \.self) { Keycap(label: $0) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(shortcut.usage)
                    Text(AppLocalization.localizedString("Works in any app where you can type."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Button(AppLocalization.localizedString("Change"), action: change).buttonStyle(.link)
            }
            .padding(14)
        }
    }
}

private struct Keycap: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.system(size: 17, weight: .medium))
            .padding(.horizontal, 12)
            .frame(minWidth: 40, minHeight: 36)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.primary.opacity(0.05)))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.primary.opacity(0.2)))
            .fixedSize()
    }
}
