// UISnapshot.swift
// Renders main-window pages to PNG files and exits, for reviewing the UI without screen recording.
//
//   VOXT_UI_SNAPSHOT_DIR=/tmp/shots  "Voxt Fast.app/Contents/MacOS/Voxt Fast"
//   VOXT_UI_SNAPSHOT_TABS=report,history   (optional; SettingsTab raw values, default: every tab)
//   VOXT_UI_SNAPSHOT_APPEARANCE=dark        (optional; light or dark, default: light)
//   VOXT_UI_SNAPSHOT_HEIGHT=1100            (optional; window height for the fast build's pages)

import AppKit

extension AppDelegate {
    func maybeRunUISnapshotAndTerminate() -> Bool {
        let environment = ProcessInfo.processInfo.environment
        guard let directory = environment["VOXT_UI_SNAPSHOT_DIR"], !directory.isEmpty else { return false }
        let output = URL(fileURLWithPath: directory, isDirectory: true)
        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

        let tabs: [SettingsTab] = environment["VOXT_UI_SNAPSHOT_TABS"]
            .flatMap { value in
                let tabs = value.split(separator: ",").compactMap { SettingsTab(rawValue: String($0)) }
                return tabs.isEmpty ? nil : tabs
            }
            ?? [.report, .general, .model, .feature, .dictionary, .history, .permissions, .hotkey, .about]
        let appearance: NSAppearance.Name = environment["VOXT_UI_SNAPSHOT_APPEARANCE"] == "dark" ? .darkAqua : .aqua
        NSApp.appearance = NSAppearance(named: appearance)

        Task { @MainActor in
            for tab in tabs {
                openMainWindow(target: SettingsNavigationTarget(tab: tab))
                if let window = mainWindowController?.window, VoxtFastProfile.isActive {
                    window.setContentSize(NSSize(width: 760, height: UISnapshotMode.windowHeight))
                }
                try? await Task.sleep(for: .milliseconds(1500))
                guard let window = mainWindowController?.window, let png = Self.capture(window) else { continue }
                try? png.write(to: output.appendingPathComponent("\(tab.rawValue).png"))
            }
            exit(0)
        }
        return true
    }

    /// Draws the window's content view. Works with the screen locked or asleep, as long as pages
    /// do not rely on scroll views to draw (see `UISnapshotMode`).
    private static func capture(_ window: NSWindow) -> Data? {
        guard let view = window.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            return nil
        }
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep.representation(using: .png, properties: [:])
    }
}

/// While snapshotting, pages lay out at full height instead of scrolling: SwiftUI skips drawing
/// scroll view content in a window that is not on screen.
enum UISnapshotMode {
    static let isActive = ProcessInfo.processInfo.environment["VOXT_UI_SNAPSHOT_DIR"]?.isEmpty == false
    static var windowHeight: CGFloat {
        CGFloat(Double(ProcessInfo.processInfo.environment["VOXT_UI_SNAPSHOT_HEIGHT"] ?? "") ?? 1100)
    }
}
