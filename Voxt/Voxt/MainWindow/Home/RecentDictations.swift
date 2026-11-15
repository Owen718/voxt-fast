// RecentDictations.swift
// The last five dictations on the home page, with a link to the full history.

import SwiftUI
import Combine

struct RecentDictations: View {
    @ObservedObject var historyStore: TranscriptionHistoryStore
    let showAll: () -> Void
    let turnOnHistory: () -> Void

    @AppStorage(AppPreferenceKey.historyEnabled) private var historyEnabled = true
    @State private var entries: [TranscriptionHistoryEntry] = []
    @State private var hasLoaded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(AppLocalization.localizedString("Recent"))
                .font(.system(size: 13, weight: .semibold))
                .padding(.leading, 2)
            PanelSection {
                if !historyEnabled {
                    PanelRow(title: AppLocalization.localizedString("History is off")) {
                        Button(AppLocalization.localizedString("Turn On in Settings"), action: turnOnHistory)
                    }
                } else if entries.isEmpty {
                    Text(AppLocalization.localizedString(hasLoaded ? "What you say will appear here." : "Loading…"))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 64)
                } else {
                    ForEach(entries) { entry in
                        DictationRow(entry: entry, timeText: Self.timeText(of: entry.createdAt), lineLimit: 2, showsMetadata: false)
                    }
                }
            }
            if historyEnabled, !entries.isEmpty {
                Button(AppLocalization.localizedString("View All"), action: showAll)
                    .buttonStyle(.link)
                    .padding(.leading, 2)
            }
        }
        .onAppear(perform: load)
        .onReceive(historyStore.$entries.dropFirst()) { _ in load() }
    }

    private func load() {
        historyStore.loadEntries(kind: .normal, limit: 5, offset: 0) { _, page in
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
