// DictionaryPage.swift
// Names and terms recognition should spell a certain way: add, edit, delete, and automatic learning.

import SwiftUI

struct DictionaryPage: View {
    @ObservedObject var model: MainWindowModel
    @ObservedObject private var store: DictionaryStore
    @AppStorage(AppPreferenceKey.dictionaryAutoLearningEnabled) private var autoLearningEnabled = true
    @State private var term = ""
    @State private var heardAs = ""
    @State private var addError: String?
    @State private var searchText = ""
    @FocusState private var isTermFocused: Bool

    /// More entries than this get a search field.
    private static let searchThreshold = 20

    init(model: MainWindowModel) {
        self.model = model
        self.store = model.dictionaryStore
    }

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("Dictionary")) {
            Text(AppLocalization.localizedString("Add names, product names and terms. Recognition will prefer the spellings here."))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            addForm
            if store.entries.count > Self.searchThreshold {
                SearchField(text: $searchText, prompt: AppLocalization.localizedString("Search terms"))
            }
            entryList
            PanelSection {
                PanelRow(
                    title: AppLocalization.localizedString("Learn new words automatically"),
                    detail: AppLocalization.localizedString("Adds names and terms that come up in your dictations.")
                ) {
                    Toggle("", isOn: $autoLearningEnabled).labelsHidden().toggleStyle(.switch)
                }
            }
        }
    }

    private var addForm: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                TextField(AppLocalization.localizedString("Term"), text: $term)
                    .focused($isTermFocused)
                    .frame(width: 150)
                TextField(AppLocalization.localizedString("Often heard as (optional, comma-separated)"), text: $heardAs)
                Button(AppLocalization.localizedString("Add"), action: add)
                    .disabled(term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .textFieldStyle(.roundedBorder)
            .onSubmit(add)
            if let addError {
                Text(addError).font(.caption).foregroundStyle(.red)
            }
        }
    }

    @ViewBuilder
    private var entryList: some View {
        let entries = filteredEntries
        if store.entries.isEmpty {
            Text(AppLocalization.localizedString(store.isLoading ? "Loading…" : "No terms yet. Add the first one above."))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.08)))
        } else if entries.isEmpty {
            Text(AppLocalization.format("No terms match “%@”.", searchText))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 64)
        } else {
            PanelSection {
                ForEach(entries) { DictionaryEntryRow(entry: $0, store: store) }
            }
        }
    }

    private var filteredEntries: [DictionaryEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard store.entries.count > Self.searchThreshold, !query.isEmpty else { return store.entries }
        return store.entries.filter { entry in
            entry.term.localizedCaseInsensitiveContains(query)
                || entry.replacementTerms.contains { $0.text.localizedCaseInsensitiveContains(query) }
        }
    }

    private func add() {
        guard !term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        do {
            try store.createManualEntry(
                term: term,
                replacementTerms: DictionaryEntryRow.spellings(from: heardAs),
                groupID: nil,
                groupNameSnapshot: nil
            )
            term = ""
            heardAs = ""
            addError = nil
            isTermFocused = true
        } catch {
            addError = error.localizedDescription
        }
    }
}
