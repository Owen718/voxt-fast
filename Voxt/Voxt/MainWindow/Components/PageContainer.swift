// PageContainer.swift
// Standard layout of a main-window page: a title, then content in a scroll view.
// Snapshot runs lay pages out at full height instead (UISnapshotMode).

import SwiftUI

struct PageContainer<Accessory: View, Content: View>: View {
    let title: String
    @ViewBuilder var accessory: () -> Accessory
    @ViewBuilder var content: () -> Content

    var body: some View {
        if UISnapshotMode.isActive {
            column.frame(maxHeight: .infinity, alignment: .top)
        } else {
            ScrollView { column }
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
    init(title: String, @ViewBuilder content: @escaping () -> Content) {
        self.init(title: title, accessory: { EmptyView() }, content: content)
    }
}
