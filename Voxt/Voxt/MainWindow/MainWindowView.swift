// MainWindowView.swift
// Root view of the fast build's main window: a fixed sidebar and one page at a time.

import SwiftUI

struct MainWindowView: View {
    @ObservedObject var model: MainWindowModel
    @ObservedObject private var readiness: ReadinessMonitor
    /// Bumped when the interface language changes, so every localized string is read again.
    @State private var languageRevision = 0

    init(model: MainWindowModel) {
        self.model = model
        self.readiness = model.readiness
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .windowBackgroundColor))
        }
        .ignoresSafeArea(.container, edges: .top)
        .id(languageRevision)
        .onReceive(NotificationCenter.default.publisher(for: .voxtInterfaceLanguageDidChange)) { _ in
            languageRevision += 1
        }
        .onAppear { readiness.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            readiness.refresh()
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(MainWindowPage.allCases) { page in
                SidebarRow(page: page, isSelected: model.page == page) { model.page = page }
            }
            Spacer()
            footer
        }
        .padding(.top, 52)
        .padding(.horizontal, 10)
        .frame(width: 184)
        .background(Color.primary.opacity(0.035))
        .background(Color(nsColor: .windowBackgroundColor))
    }

    @ViewBuilder
    private var detail: some View {
        switch model.page {
        case .home: HomePage(model: model)
        case .history: HistoryPage(model: model)
        case .dictionary: DictionaryPage(model: model)
        case .settings: SettingsPage(model: model)
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            if !readiness.issues.isEmpty {
                Circle().fill(.orange).frame(width: 7, height: 7)
                    .help(AppLocalization.localizedString("Voxt is not ready yet. See Home."))
            }
            Text(verbatim: "Voxt Fast \(Self.version)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 14)
    }

    private static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}

private struct SidebarRow: View {
    let page: MainWindowPage
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(page.title, systemImage: page.symbol)
                .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isSelected ? Color.primary.opacity(0.08) : .clear)
                )
                .foregroundStyle(isSelected ? Color.primary : Color.secondary)
        }
        .buttonStyle(.plain)
    }
}
