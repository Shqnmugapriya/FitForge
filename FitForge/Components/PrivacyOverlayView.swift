import SwiftUI

/// Opaque privacy shield displayed over app content in inactive/background snapshots across all appearances.
struct PrivacyOverlayView: View {
    var body: some View {
        ZStack {
            Theme.primaryBackground
                .ignoresSafeArea()

            VStack(spacing: 16) {
                FitForgeEmblemView(size: 84)

                HStack(spacing: 0) {
                    Text("FIT")
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(Theme.primaryText)
                    Text("FORGE")
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(Theme.denimBlue)
                }
                .tracking(2)

                Label("Session Protected", systemImage: "lock.shield.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("FitForge privacy screen active")
    }
}
