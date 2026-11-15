// HistoryPage.swift
// Past dictations: search, a list grouped by day that loads more as it scrolls, and Clear.

import SwiftUI
import Combine

struct HistoryPage: View {
    @ObservedObject var model: MainWindowModel
    @StateObject private var feed: HistoryFeed
    @AppStorage(AppPreferenceKey.historyEnabled) private var historyEnabled = true
    @State private var searchText = ""
    @State private var isConfirmingClear = false

    init(model: MainWindowModel) {
        self.model = model
        _feed = StateObject(wrappedValue: HistoryFeed(store: model.historyStore))
    }

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("History")) {
            if historyEnabled {
                toolbar
                list
            } else {
                disabledState
            }
        }
        .task(id: searchText) {
            if feed.hasLoaded {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
            }
            feed.search(searchText.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        .onReceive(model.historyStore.$entries.dropFirst()) { _ in feed.refresh() }
        .confirmationDialog(
            AppLocalization.localizedString("Clear all dictation history?"),
            isPresented: $isConfirmingClear
        ) {
            Button(AppLocalization.localizedString("Clear History"), role: .destructive) { feed.clear() }
        } message: {
            Text(AppLocalization.localizedString("This deletes every saved dictation from this Mac. It can't be undone."))
        }
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            SearchField(text: $searchText, prompt: AppLocalization.localizedString("Search dictations"))
            Button(AppLocalization.localizedString("Clear…")) { isConfirmingClear = true }
                .disabled(feed.totalCount == 0 && feed.query.isEmpty)
        }
    }

    @ViewBuilder
    private var list: some View {
        if !feed.hasLoaded {
            ProgressView()
                .controlSize(.small)
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
        } else if feed.entries.isEmpty {
            emptyState
        } else {
            LazyVStack(alignment: .leading, spacing: 20) {
                ForEach(feed.days, id: \.day) { group in
                    PanelSection(title: DictationRow.dayTitle(of: group.day)) {
                        ForEach(group.entries) { entry in
                            DictationRow(entry: entry, timeText: DictationRow.time(of: entry.createdAt)) {
                                feed.delete(entry)
                            }
                        }
                    }
                }
                if feed.hasMore {
                    // A new id per page so the next page loads even if this stays on screen.
                    ProgressView()
                        .controlSize(.small)
                        .frame(maxWidth: .infinity)
                        .id(feed.entries.count)
                        .onAppear { feed.loadMore() }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            if feed.query.isEmpty {
                Text(AppLocalization.localizedString("No dictations yet")).font(.headline)
                Text(AppLocalization.localizedString("What you say will appear here."))
                    .foregroundStyle(.secondary)
            } else {
                Text(AppLocalization.format("No dictations match “%@”.", feed.query))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }

    private var disabledState: some View {
        VStack(spacing: 8) {
            Image(systemName: "clock.badge.xmark")
                .font(.system(size: 34))
                .foregroundStyle(.tertiary)
            Text(AppLocalization.localizedString("History is off")).font(.headline)
            Text(AppLocalization.localizedString("New dictations are not saved on this Mac."))
                .foregroundStyle(.secondary)
            Button(AppLocalization.localizedString("Turn On in Settings")) { model.showSettings(.privacy) }
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 72)
    }
}
