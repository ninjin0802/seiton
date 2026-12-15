import SwiftUI

/// Vendored `spinner-ring.svg`, spun continuously so it is obvious the app is working.
/// Angle is derived from the clock (one turn per 0.75 s, linear) — same effect as a
/// `.linear(duration: 0.75).repeatForever` animation without needing `@State`, which is a
/// macro in the macOS 27 SDK and its plugin isn't shipped with Command Line Tools.
struct RingSpinner: View {
    let size: CGFloat

    init(size: CGFloat = 28) { self.size = size }

    var body: some View {
        TimelineView(.animation) { context in
            let turns = context.date.timeIntervalSinceReferenceDate / 0.75
            Icon("spinner-ring", size: size)
                .rotationEffect(.degrees((turns - turns.rounded(.down)) * 360))
                .transaction { $0.animation = nil }  // ignore animations inherited from the parent
        }
        .accessibilityLabel("処理中")
    }
}
