import SwiftUI

/// A row that becomes a column at accessibility Dynamic Type sizes, so paired
/// controls (Import / Record, Discard / Stop & Save) never truncate to "I…".
///
/// Rows of text (library rows) pass `columnAlignment: .leading` and put a
/// `Spacer(minLength: 0)` between the halves: it pushes them apart as a row and
/// collapses as a column.
struct SVAdaptiveStack<Content: View>: View {
    var spacing: CGFloat = SVSpacing.md
    var columnAlignment: HorizontalAlignment = .center
    @ViewBuilder var content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: columnAlignment, spacing: spacing))
            : AnyLayout(HStackLayout(spacing: spacing))
        layout { content }
    }
}

#Preview("Accessibility size") {
    SVAdaptiveStack {
        SVCapsuleButton(title: "Import", systemImage: "square.and.arrow.down") {}
        SVCapsuleButton(title: "Record", systemImage: "mic.fill", style: .secondary) {}
    }
    .padding()
    .background(Color.sv.canvas)
    .environment(\.dynamicTypeSize, .accessibility5)
}
