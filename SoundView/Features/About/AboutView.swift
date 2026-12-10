import SwiftUI

/// Credits + privacy surface. The Demucs attribution (Meta AI Research) lives
/// here, and so does the privacy statement: separation, mixing and export run on
/// device, nothing goes to any server of ours, and the library lives in the
/// user's own iCloud Drive or on this device (docs/RELEASE.md launch checklist).
struct AboutView: View {
    @Environment(\.appEnvironment) private var environment

    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return String(localized: "Version \(short) (\(build))")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SVSpacing.xl) {
                VStack(alignment: .leading, spacing: SVSpacing.xs) {
                    Text(verbatim: "SoundView")
                        .svLargeTitle()
                    Text(version)
                        .svCaption()
                }

                card(title: "Your privacy") {
                    Text("""
                    Separation, mixing and export run on this device. SoundView sends nothing \
                    to any server of ours, and there is no account.
                    """)
                    Text("""
                    When iCloud is on, your library is stored in your own iCloud Drive. \
                    Otherwise it stays on this device.
                    """)
                    Text(environment.storageDisplaySentence)
                        .foregroundStyle(Color.sv.textSecondary)
                }

                card(title: "Separation model") {
                    Text("""
                    Studio separation uses Demucs (Hybrid Transformer Demucs, htdemucs_ft) by \
                    Meta AI Research. All four fine-tuned models are bundled and run on this device.
                    """)
                    Text(verbatim: "facebookresearch/demucs · Défossez et al.")
                        .foregroundStyle(Color.sv.textSecondary)
                }

                card(title: "Demucs — credits & license") {
                    Text(Self.demucsNotice)
                        .font(SVTypography.caption)
                        .foregroundStyle(Color.sv.textSecondary)
                        .textSelection(.enabled)
                }
            }
            .padding(SVSpacing.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.sv.canvas)
        .accessibilityIdentifier(A11yID.About.screen)
    }

    private func card(title: LocalizedStringResource, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: SVSpacing.sm) {
            Text(title)
                .svHeadline()
            content()
                .font(SVTypography.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SVSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: SVRadius.card, style: .continuous)
                .fill(Color.sv.surface)
        )
    }

    static let demucsNotice = String(localized: """
    Separation is powered by Demucs, © Meta Platforms, Inc. and affiliates \
    (github.com/facebookresearch/demucs). The Demucs source code is released \
    under the MIT License.

    The bundled htdemucs_ft model weights are released by Meta for research and \
    personal use under CC-BY-NC 4.0. SoundView is a free, open-source, \
    non-commercial project and bundles them on that basis. Separation runs on \
    this device; no audio is sent to any server of ours.

    Paper: Alexandre Défossez, “Hybrid Transformers for Music Source Separation,” \
    ISMIR 2023 (arXiv:2211.08553). Please cite it if you build on this work.
    """, comment: "About screen: Demucs credits and license notice")
}

#Preview {
    AboutView()
        .environment(\.appEnvironment, .preview)
}
