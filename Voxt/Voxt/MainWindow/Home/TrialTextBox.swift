// TrialTextBox.swift
// A plain multi-line text box for trying dictation: wraps at its full width, scrolls when full,
// and can be cleared.

import SwiftUI

struct TrialTextBox: View {
    @Binding var text: String
    let placeholder: String

    var body: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $text)
                .font(.body)
                .scrollContentBackground(.hidden)
                .frame(maxWidth: .infinity, minHeight: 84, maxHeight: 160)
            if text.isEmpty {
                Text(placeholder)
                    .foregroundStyle(.tertiary)
                    .padding(.leading, 5)
                    .allowsHitTesting(false)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 8)
        .overlay(alignment: .bottomTrailing) {
            if !text.isEmpty {
                Button(AppLocalization.localizedString("Clear")) { text = "" }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .padding(8)
            }
        }
    }
}
