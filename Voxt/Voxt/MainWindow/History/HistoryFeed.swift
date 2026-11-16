// HistoryFeed.swift
// Pages of dictation history for the History page, filtered by a search query.

import Foundation
import Combine

@MainActor
final class HistoryFeed: ObservableObject {
    @Published private(set) var entries: [TranscriptionHistoryEntry] = []
    @Published private(set) var totalCount = 0
    @Published private(set) var hasLoaded = false
    @Published private(set) var query = ""

    private let store: TranscriptionHistoryStore
    private let pageSize = 40
    private var isLoading = false
    /// Drops the results of loads that a newer load has replaced.
    private var generation = 0

    init(store: TranscriptionHistoryStore) {
        self.store = store
    }

    var hasMore: Bool { entries.count < totalCount }

    func search(_ query: String) {
        self.query = query
        load(offset: 0, limit: pageSize)
    }

    /// Reloads what is already shown, e.g. after a new dictation arrived.
    func refresh() {
        load(offset: 0, limit: max(pageSize, entries.count))
    }

    func loadMore() {
        guard hasMore, !isLoading else { return }
        load(offset: entries.count, limit: pageSize)
    }

    func delete(_ entry: TranscriptionHistoryEntry) {
        guard store.delete(id: entry.id) else { return }
        entries.removeAll { $0.id == entry.id }
        totalCount = max(0, totalCount - 1)
    }

    func clear() {
        guard store.clear(kind: .normal) else { return }
        entries = []
        totalCount = 0
    }

    /// Entries grouped by calendar day, newest first.
    var days: [(day: Date, entries: [TranscriptionHistoryEntry])] {
        var groups: [(day: Date, entries: [TranscriptionHistoryEntry])] = []
        for entry in entries {
            let day = Calendar.current.startOfDay(for: entry.createdAt)
            if groups.last?.day == day {
                groups[groups.count - 1].entries.append(entry)
            } else {
                groups.append((day, [entry]))
            }
        }
        return groups
    }

    private func load(offset: Int, limit: Int) {
        generation += 1
        let current = generation
        isLoading = true
        store.loadEntries(kind: .normal, query: query, limit: limit, offset: offset) { [weak self] count, page in
            guard let self, current == self.generation else { return }
            self.entries = offset == 0 ? page : self.entries + page
            self.totalCount = count
            self.isLoading = false
            self.hasLoaded = true
        }
    }
}
