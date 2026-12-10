import SwiftUI

/// Every design-system tier on one screen — the taste checkpoint.
/// Preview this (dark + AX5) before shipping any visual change.
/// `ScreenshotReviewTests.testCaptureCatalogAtLargestDynamicType` captures it at
/// AX5 (DEBUG `-designCatalog`). Not reachable from release UI.
struct DesignSystemCatalog: View {
    @State private var volume: Float = 0.7

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SVSpacing.xl) {
                section("Atoms — Palette") {
                    SVAdaptiveStack(spacing: SVSpacing.sm) {
                        swatch("Pine 950", .sv.canvas)
                        swatch("Pine 900", .sv.surface)
                        swatch("Fern", .sv.accent)
                        swatch("Amber", .sv.edit)
                        swatch("Signal", .sv.record)
                    }
                }

                section("Atoms — Type") {
                    VStack(alignment: .leading, spacing: SVSpacing.xs) {
                        Text("Large Title").svLargeTitle()
                        Text("Headline").svHeadline()
                        Text("Body").svBody()
                        Text("Caption").svCaption()
                        Text("1:27.8").svTimecode(large: true)
                    }
                }

                section("Molecules") {
                    VStack(alignment: .leading, spacing: SVSpacing.md) {
                        SVAdaptiveStack(spacing: SVSpacing.md) {
                            SVCapsuleButton(title: "Import", systemImage: "square.and.arrow.down") {}
                            SVCapsuleButton(title: "Record", systemImage: "mic.fill", style: .secondary) {}
                        }
                        SVAdaptiveStack(spacing: SVSpacing.lg) {
                            SVMuteSoloButtons(
                                stemName: "Vocals", isMuted: false, isSoloed: false, onMute: {}, onSolo: {}
                            )
                            SVMuteSoloButtons(stemName: "Drums", isMuted: true, isSoloed: false, onMute: {}, onSolo: {})
                            SVMuteSoloButtons(stemName: "Bass", isMuted: false, isSoloed: true, onMute: {}, onSolo: {})
                            SVLaneStateBadge(isMuted: false, isSoloed: true)
                            SVLaneStateBadge(isMuted: true, isSoloed: false)
                            SVStemBadge(count: 5)
                        }
                        SVVolumeSlider(volume: $volume, tint: LaneColorMath.color(forStemIndex: 2))
                            .frame(width: 200)
                        SVAdaptiveStack(spacing: SVSpacing.md) {
                            SVDebugBadge(label: "catalog sample")
                            SVReturnToPlayheadChip {}
                        }
                    }
                }

                section("Organisms") {
                    VStack(alignment: .leading, spacing: SVSpacing.md) {
                        SVLoadingWave(color: LaneColorMath.color(forStemIndex: 3))
                            .frame(height: 56)
                        SVTimeRuler(visible: .init(start: 58, end: 70))
                        SVWaveformCanvas(
                            waveform: Self.sampleTiers,
                            visible: .init(start: 60, end: 72),
                            playhead: 64,
                            color: LaneColorMath.color(forStemIndex: 0)
                        )
                        .frame(height: 80)
                        SVTransportBar(isPlaying: false, onSkipBack: {}, onTogglePlay: {}, onSkipForward: {})
                        SVSyncStatusLine(status: .syncedWithiCloud)
                        SVQualityPicker(selection: .constant(.studio), isAvailable: { $0 == .studio })
                    }
                }

                section("Lane colors (golden-angle, red band skipped)") {
                    laneSwatches(highContrast: false)
                }

                section("Lane colors — Increase Contrast") {
                    laneSwatches(highContrast: true)
                }
            }
            .padding(SVSpacing.xl)
        }
        .background(Color.sv.canvas)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: SVSpacing.sm) {
            Text(title)
                .font(SVTypography.caption.weight(.semibold))
                .foregroundStyle(Color.sv.textSecondary)
                .textCase(.uppercase)
            content()
        }
    }

    /// The six lane colours with the stem name each one carries in a 6-stem split,
    /// written in that colour on the lane surface, as lanes show them.
    private func laneSwatches(highContrast: Bool) -> some View {
        SVAdaptiveStack(spacing: SVSpacing.sm) {
            // Indices, not `enumerated()`: its RandomAccessCollection conformance needs iOS 26.
            ForEach(StemCatalog.sixStemNames.indices, id: \.self) { index in
                Text(verbatim: StemCatalog.localizedName(StemCatalog.sixStemNames[index]))
                    .font(SVTypography.headline)
                    .foregroundStyle(LaneColorMath.color(forStemIndex: index, highContrast: highContrast))
                    .padding(SVSpacing.xs)
                    .background(Color.sv.surface, in: .rect(cornerRadius: SVRadius.badge))
            }
        }
    }

    private func swatch(_ name: String, _ color: Color) -> some View {
        VStack(spacing: SVSpacing.xs) {
            RoundedRectangle(cornerRadius: SVRadius.badge)
                .fill(color)
                .frame(width: 48, height: 32)
                .overlay(
                    RoundedRectangle(cornerRadius: SVRadius.badge)
                        .strokeBorder(Color.sv.textPrimary.opacity(0.15))
                )
            Text(name)
                .font(SVTypography.caption)
                .foregroundStyle(Color.sv.textSecondary)
                .fixedSize()
        }
    }

    private static let sampleTiers: WaveformTiers = {
        let peaks = (0..<2_048).map { index -> PeakDecimation.Peak in
            let value = Float(abs(sin(Double(index) * 0.045)) * 0.75 + 0.12)
            return PeakDecimation.Peak(min: -value, max: value)
        }
        return WaveformTiers(tiers: [2_048: peaks], duration: 300)
    }()
}

#Preview("Catalog · Dark") {
    DesignSystemCatalog()
}

#Preview("Catalog · AX5") {
    DesignSystemCatalog()
        .environment(\.dynamicTypeSize, .accessibility5)
}
