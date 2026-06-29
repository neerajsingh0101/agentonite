import SwiftUI
import AppKit

/// Shows prompt text collapsed to `collapsedLineLimit` lines, revealing a
/// "Show more" toggle only when the text actually overflows that limit.
struct ExpandablePromptText: View {
    let text: String
    var collapsedLineLimit: Int = 10

    @State private var expanded = false
    @State private var isTruncated = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(AppFont.prompt)
                .lineLimit(expanded ? nil : collapsedLineLimit)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    GeometryReader { geo in
                        Color.clear
                            .onAppear { recompute(width: geo.size.width) }
                            .onChange(of: geo.size.width) { recompute(width: $0) }
                    }
                )

            if isTruncated {
                ShowMoreButton(expanded: $expanded)
            }
        }
    }

    /// Estimate how many wrapped lines `text` needs at the given width and flag
    /// truncation if it exceeds the collapsed limit. (14 == AppFont.prompt size.)
    private func recompute(width: CGFloat) {
        guard width > 0 else { return }
        let font = NSFont.systemFont(ofSize: 14)
        let bounding = (text as NSString).boundingRect(
            with: NSSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font]
        )
        let lineHeight = ceil(font.ascender - font.descender + font.leading)
        let lines = lineHeight > 0 ? Int(ceil(bounding.height / lineHeight)) : 0
        let truncated = lines > collapsedLineLimit
        if truncated != isTruncated { isTruncated = truncated }
    }
}

/// Plain, understated toggle with an underline + pointing-hand cursor on hover.
private struct ShowMoreButton: View {
    @Binding var expanded: Bool
    @State private var hovering = false

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { expanded.toggle() }
        } label: {
            Text(expanded ? "Show less" : "Show more")
                .font(AppFont.meta)
                .foregroundStyle(.secondary)
                .underline(hovering)
        }
        .buttonStyle(.plain)
        .onHover { inside in
            hovering = inside
            if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}
