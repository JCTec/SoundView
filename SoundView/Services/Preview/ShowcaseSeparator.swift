import Foundation

/// A separator that stops mid-run, for marketing screenshots
/// (`-showcaseSeparation`): 62% done with Vocals and Drums found, holding
/// there until the screen goes away. The capture is then the same every time,
/// whatever the machine's speed.
///
/// Never used outside that launch argument; real separation is `StemSeparator`.
struct ShowcaseSeparator: StemSeparating {
    func separate(
        packageID: String,
        mode: StemMode,
        quality: SeparationQuality
    ) -> AsyncThrowingStream<StemEvent, Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(.progress(0.62, eta: nil))
            continuation.yield(.found(StemDescriptor(id: "showcase-vocals", name: "Vocals", index: 0)))
            continuation.yield(.found(StemDescriptor(id: "showcase-drums", name: "Drums", index: 1)))
            // No finish: the run "continues" until the view cancels the stream.
        }
    }
}
