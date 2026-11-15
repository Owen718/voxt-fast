// PageContainer.swift
// Standard layout of a main-window page: a title, then content in a scroll view.
// Snapshot runs lay pages out at full height instead (UISnapshotMode).

import SwiftUI

struct PageContainer<Accessory: View, Content: View>: View {
    let title: String
    /// When set, the page scrolls to the view with this `.id` and clears the binding.
    var scrollTarget: Binding<SettingsAnchor?>?
    @ViewBuilder var accessory: () -> Accessory
    @ViewBuilder var content: () -> Content

    init(
        title: String,
        scrollTarget: Binding<SettingsAnchor?>? = nil,
        @ViewBuilder accessory: @escaping () -> Accessory,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.scrollTarget = scrollTarget
        self.accessory = accessory
        self.content = content
    }

    var body: some View {
        if UISnapshotMode.isActive {
            Color.clear.overlay(alignment: .top) { column }.clipped()
        } else {
            ScrollViewReader { proxy in
                ScrollView { column }
                    .onAppear { scroll(proxy) }
                    .onChange(of: scrollTarget?.wrappedValue) { scroll(proxy) }
            }
        }
    }

    private func scroll(_ proxy: ScrollViewProxy) {
        guard let target = scrollTarget?.wrappedValue else { return }
        DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(target, anchor: .top) }
            scrollTarget?.wrappedValue = nil
        }
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.title2.weight(.semibold))
                Spacer()
                accessory()
            }
            content()
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 24)
        .frame(maxWidth: 680, alignment: .leading)
        .frame(maxWidth: .infinity)
    }
}

extension PageContainer where Accessory == EmptyView {
    init(
        title: String,
        scrollTarget: Binding<SettingsAnchor?>? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(title: title, scrollTarget: scrollTarget, accessory: { EmptyView() }, content: content)
    }
}
