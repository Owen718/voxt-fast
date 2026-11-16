// RecentDictations.swift
// The last five dictations on the home page, with a link to the full history.

import SwiftUI
import Combine

struct RecentDictations: View {
    @ObservedObject var historyStore: TranscriptionHistoryStore
    let showAll: () -> Void

    @State private var entries: [TranscriptionHistoryEntry] = []
    @State private var hasLoaded = false
    /// Drops the result of a load that a newer load has replaced.
    @State private var generation = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(AppLocalization.localizedString("Recent"))
                .font(.system(size: 13, weight: .semibold))
                .padding(.leading, 2)
            PanelSection {
                if entries.isEmpty {
                    Text(AppLocalization.localizedString(hasLoaded ? "What you say will appear here." : "Loading…"))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 64)
                } else {
                    ForEach(entries) { entry in
                        DictationRow(entry: entry, timeText: Self.timeText(of: entry.createdAt), lineLimit: 2, showsMetadata: false)
                    }
                }
            }
            if !entries.isEmpty {
                Button(AppLocalization.localizedString("View All"), action: showAll)
                    .buttonStyle(.link)
                    .padding(.leading, 2)
            }
        }
        .onAppear(perform: load)
        .onReceive(historyStore.$entries.dropFirst()) { _ in load() }
    }

    private func load() {
        generation += 1
        let current = generation
        historyStore.loadEntries(kind: .normal, limit: 5, offset: 0) { _, page in
            guard current == generation else { return }
            entries = page
            hasLoaded = true
        }
    }

    /// Time for today's entries, "Yesterday", or the date for older ones.
    private static func timeText(of date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return DictationRow.time(of: date) }
        if calendar.isDateInYesterday(date) { return AppLocalization.localizedString("Yesterday") }
        return date.formatted(.dateTime.month(.abbreviated).day().locale(AppLocalization.locale))
    }
}
