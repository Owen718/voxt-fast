// DictationRow.swift
// One dictation in a list: time, text and, on hover, Copy and Delete. Used by Home and History.

import SwiftUI

struct DictationRow: View {
    let entry: TranscriptionHistoryEntry
    let timeText: String
    /// Lines shown before the row is expanded.
    var lineLimit = 3
    var showsMetadata = true
    var onDelete: (() -> Void)?

    @State private var isHovered = false
    @State private var isExpanded = false
    @State private var didCopy = false
    @State private var isConfirmingDelete = false
    @State private var shownHeight: CGFloat = 0
    @State private var fullHeight: CGFloat = 0

    private var text: String { Self.text(of: entry) }
    private var isTruncated: Bool { fullHeight > shownHeight + 1 }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(timeText)
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 64, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                textView
                if showsMetadata, let metadata = Self.metadata(of: entry) {
                    Text(metadata)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if isExpanded {
                    Button(AppLocalization.localizedString("Show Less")) { isExpanded = false }
                        .buttonStyle(.link)
                        .font(.caption)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            tools
                .opacity(isHovered || didCopy ? 1 : 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .onTapGesture {
            if isTruncated, !isExpanded { isExpanded = true }
        }
        .contextMenu {
            Button(AppLocalization.localizedString("Copy"), action: copy)
            if onDelete != nil {
                Button(AppLocalization.localizedString("Delete"), role: .destructive) { isConfirmingDelete = true }
            }
        }
        .confirmationDialog(
            AppLocalization.localizedString("Delete this dictation?"),
            isPresented: $isConfirmingDelete
        ) {
            Button(AppLocalization.localizedString("Delete"), role: .destructive) { onDelete?() }
        } message: {
            Text(AppLocalization.localizedString("This can't be undone."))
        }
    }

    @ViewBuilder
    private var textView: some View {
        if isExpanded {
            Text(text)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(text)
                .lineLimit(lineLimit)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { shownHeight = $0 }
                .background(alignment: .topLeading) {
                    Text(text)
                        .fixedSize(horizontal: false, vertical: true)
                        .hidden()
                        .onGeometryChange(for: CGFloat.self, of: \.size.height) { fullHeight = $0 }
                }
        }
    }

    private var tools: some View {
        HStack(spacing: 2) {
            Button(action: copy) {
                Image(systemName: didCopy ? "checkmark" : "doc.on.doc")
                    .frame(width: 22, height: 22)
            }
            .help(AppLocalization.localizedString(didCopy ? "Copied" : "Copy"))
            if onDelete != nil {
                Button { isConfirmingDelete = true } label: {
                    Image(systemName: "trash")
                        .frame(width: 22, height: 22)
                }
                .help(AppLocalization.localizedString("Delete"))
            }
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.secondary)
    }

    private func copy() {
        copyStringToPasteboard(text)
        didCopy = true
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            didCopy = false
        }
    }
}

extension DictationRow {
    /// The text as inserted, with dictionary corrections applied.
    static func text(of entry: TranscriptionHistoryEntry) -> String {
        HistoryCorrectionPresentation.correctedText(for: entry.text, snapshots: entry.dictionaryCorrectionSnapshots)
    }

    /// "Notes · Audio 4.2 s · Recognition 86 ms · Cleanup 0.4 s"; parts that were not recorded are left out.
    static func metadata(of entry: TranscriptionHistoryEntry) -> String? {
        var parts: [String] = []
        if let app = entry.focusedAppName?.trimmingCharacters(in: .whitespacesAndNewlines), !app.isEmpty {
            parts.append(app)
        }
        if let seconds = entry.audioDurationSeconds, seconds > 0 {
            parts.append(AppLocalization.format("Audio %@", duration(seconds)))
        }
        if let seconds = entry.transcriptionProcessingDurationSeconds, seconds > 0 {
            parts.append(AppLocalization.format("Recognition %@", duration(seconds)))
        }
        if let seconds = entry.llmDurationSeconds, seconds > 0 {
            parts.append(AppLocalization.format("Cleanup %@", duration(seconds)))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func duration(_ seconds: TimeInterval) -> String {
        seconds < 1
            ? AppLocalization.format("%d ms", Int((seconds * 1000).rounded()))
            : AppLocalization.format("%.1f s", seconds)
    }

    static func time(of date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(AppLocalization.locale))
    }

    /// "Today", "Yesterday", "Sun, Nov 2", or with the year when it is not this year.
    static func dayTitle(of day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return AppLocalization.localizedString("Today") }
        if calendar.isDateInYesterday(day) { return AppLocalization.localizedString("Yesterday") }
        let style: Date.FormatStyle = calendar.isDate(day, equalTo: .now, toGranularity: .year)
            ? .dateTime.weekday(.abbreviated).month(.abbreviated).day()
            : .dateTime.year().month(.abbreviated).day()
        return day.formatted(style.locale(AppLocalization.locale))
    }
}
