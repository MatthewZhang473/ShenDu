import SwiftUI

/// The lettering and seal from the app icon, shown wherever the app introduces itself.
///
/// Assets → Logo is the icon's artwork with the paper background removed, so it sits
/// directly on whatever is behind it. If the icon changes, replace that image too.
/// `size` is the height.
struct Logo: View {
    var size: CGFloat

    var body: some View {
        Image("Logo")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(height: size)
            .accessibilityLabel("慎独")
    }
}
