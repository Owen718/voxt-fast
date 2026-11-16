// DictionaryEntryRow.swift
// One dictionary term with its "often heard as" spellings; Edit and Delete appear on hover.

import SwiftUI

struct DictionaryEntryRow: View {
    let entry: DictionaryEntry
    let store: DictionaryStore

    @State private var isHovered = false
    @State private var isEditing = false
    @State private var term = ""
    @State private var heardAs = ""
    /// The spellings when editing began; saved unchanged unless the user edits the text.
    @State private var originalSpellings: [String] = []
    @State private var error: String?
    @State private var isConfirmingDelete = false

    var body: some View {
        Group {
            if isEditing { editor } else { display }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: 38)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .confirmationDialog(
            AppLocalization.format("Delete “%@” from the dictionary?", entry.term),
            isPresented: $isConfirmingDelete
        ) {
            Button(AppLocalization.localizedString("Delete"), role: .destructive) { store.delete(id: entry.id) }
        } message: {
            Text(AppLocalization.localizedString("This can't be undone."))
        }
    }

    private var display: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.term)
                if let caption {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            HStack(spacing: 2) {
                Button(action: startEditing) {
                    Image(systemName: "pencil").frame(width: 22, height: 22)
                }
                .help(AppLocalization.localizedString("Edit"))
                Button { isConfirmingDelete = true } label: {
                    Image(systemName: "trash").frame(width: 22, height: 22)
                }
                .help(AppLocalization.localizedString("Delete"))
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .opacity(isHovered ? 1 : 0)
        }
        .contextMenu {
            Button(AppLocalization.localizedString("Edit"), action: startEditing)
            Button(AppLocalization.localizedString("Delete"), role: .destructive) { isConfirmingDelete = true }
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                TextField(AppLocalization.localizedString("Term"), text: $term)
                    .frame(width: 140)
                TextField(AppLocalization.localizedString("Often heard as (optional, comma-separated)"), text: $heardAs)
                Button(AppLocalization.localizedString("Cancel")) { isEditing = false }
                Button(AppLocalization.localizedString("Save"), action: save)
                    .buttonStyle(.borderedProminent)
                    .disabled(term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .textFieldStyle(.roundedBorder)
            .onSubmit(save)
            .onExitCommand { isEditing = false }
            if let error {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
    }

    /// "Learned automatically · Often heard as vox, box"
    private var caption: String? {
        var parts: [String] = []
        if entry.source != .manual {
            parts.append(AppLocalization.localizedString("Learned automatically"))
        }
        let spellings = entry.replacementTerms.map(\.text)
        if !spellings.isEmpty {
            parts.append(AppLocalization.format("Often heard as %@", spellings.joined(separator: Self.separator)))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func startEditing() {
        term = entry.term
        originalSpellings = entry.replacementTerms.map(\.text)
        heardAs = originalSpellings.joined(separator: Self.separator)
        error = nil
        isEditing = true
    }

    private func save() {
        // A spelling may itself contain a comma, so only text the user changed is split again.
        let spellings = heardAs == originalSpellings.joined(separator: Self.separator)
            ? originalSpellings
            : Self.spellings(from: heardAs)
        do {
            try store.updateEntry(
                id: entry.id,
                term: term,
                replacementTerms: spellings,
                categoryID: entry.categoryID,
                categoryNameSnapshot: entry.categoryNameSnapshot,
                groupID: entry.groupID,
                groupNameSnapshot: entry.groupNameSnapshot
            )
            isEditing = false
        } catch {
            self.error = error.localizedDescription
        }
    }

    private static let separator = ", "

    /// Splits "vox, box，boks" into separate spellings.
    static func spellings(from text: String) -> [String] {
        text.components(separatedBy: CharacterSet(charactersIn: ",，、;；\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}
