import SwiftUI

/// Banner for screens that still show placeholder content instead of the user's data.
public struct PreviewNotice: View {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var body: some View {
        Label {
            Text(message)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "eye.trianglebadge.exclamationmark")
        }
        .foregroundStyle(.secondary)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.12)))
        .accessibilityElement(children: .combine)
    }
}
