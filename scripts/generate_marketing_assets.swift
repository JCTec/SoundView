#!/usr/bin/env swift
//
// Renders SoundView's marketing images: captioned screenshots at App Store
// image sizes, Instagram feed posts and README artwork. Ported from Dyslexify's
// Scripts/generate_appstore_assets.swift.
//
// SoundView is not distributed on the App Store (the bundled Demucs weights are
// CC-BY-NC, see NOTICE.md). The App Store sizes are simply the most useful set
// of device frames; nothing here uploads anything.
//
//     swift scripts/generate_marketing_assets.swift      (or: make marketing)
//
// or, more usually, via the lane that captures fresh screenshots first:
//
//     bundle exec fastlane screenshots
//
// Captions, palettes, and device targets all come from Marketing/copy.json.
// Run it from the repository root, or set SOUNDVIEW_PROJECT_ROOT.
//
// Environment overrides:
//   SOUNDVIEW_PROJECT_ROOT  repository root (default: current directory)
//   SCREENSHOT_INPUT_DIR    where raw captures live (default: search order below)
//   APPSTORE_OUTPUT_DIR     App Store asset output (default: AppStoreAssets)
//   DOCS_ASSET_DIR          README artwork output (default: docs/assets)
//   INSTAGRAM_OUTPUT_DIR    Instagram post output (default: the `instagram.directory`
//                           in Marketing/copy.json)

import AppKit
import Foundation

// MARK: - Paths

let environment = ProcessInfo.processInfo.environment

let projectRoot = URL(
    fileURLWithPath: environment["SOUNDVIEW_PROJECT_ROOT"] ?? FileManager.default.currentDirectoryPath,
    isDirectory: true
)

func resolvedDirectory(_ override: String?, default defaultPath: String) -> URL {
    if let override, !override.isEmpty {
        return URL(fileURLWithPath: override, isDirectory: true)
    }
    return projectRoot.appendingPathComponent(defaultPath, isDirectory: true)
}

let outputRoot = resolvedDirectory(environment["APPSTORE_OUTPUT_DIR"], default: "AppStoreAssets")
let docsAssetRoot = resolvedDirectory(environment["DOCS_ASSET_DIR"], default: "docs/assets")
let copyFile = projectRoot.appendingPathComponent("Marketing/copy.json")
let committedCaptureRoot = projectRoot.appendingPathComponent("AppStoreSimulatorCaptures", isDirectory: true)
let fastlaneCaptureRoot = projectRoot.appendingPathComponent("fastlane/screenshots/en-US", isDirectory: true)
/// Written by scripts/generate_app_icon.swift (a placeholder until real artwork exists).
let appIconPath = "Marketing/AppIcon-1024.png"

// MARK: - Configuration model

struct MarketingCopy: Decodable {
    struct Gradient: Decodable {
        let top: [CGFloat]
        let bottom: [CGFloat]
    }

    struct App: Decodable {
        let name: String
        let tagline: String
        let heroMeta: String
        let heroGradient: Gradient
        let heroTitleColor: [CGFloat]
        let heroSubtitleColor: [CGFloat]
        let heroMetaColor: [CGFloat]
    }

    struct Screenshot: Decodable {
        let id: String
        let showcaseFilename: String
        let title: String
        let subtitle: String
        let gradient: Gradient
        let titleColor: [CGFloat]
        let subtitleColor: [CGFloat]

        /// Raw captures keep their `id` as the filename.
        var plainFilename: String { "\(id).png" }
    }

    /// How a target's frames are laid out. Decoding an unknown value fails the
    /// run rather than silently rendering it as an iPhone.
    enum Style: String, Decodable {
        case iphone
        case ipad
        case mac
    }

    struct Target: Decodable {
        let id: String
        let displayName: String
        let width: CGFloat
        let height: CGFloat
        let sourceDevice: String
        let plainDirectory: String?
        let showcaseDirectory: String
        let style: Style

        /// Takes the first N screenshots in declaration order. `screenshots`
        /// wins over this where a target needs a set that is not a prefix.
        let limit: Int?

        /// An explicit set of screenshot ids, in the order they should render.
        /// A target uses this when the default order does not suit it — the Mac
        /// composite, for one, drops a frame whose empty state sits below the
        /// crop and would leave most of a landscape window blank.
        let screenshots: [String]?

        /// Source pixels taken off the top of the capture before it is used.
        /// The Mac composite drops the source device's status bar this way — a
        /// simulator clock and a battery icon inside a Mac window is the one
        /// detail that gives the whole frame away.
        let sourceStatusBarInset: CGFloat?

        /// Mirrors this target's raw captures into `AppStoreSimulatorCaptures/`
        /// under their device-qualified name, so `fastlane marketing` can
        /// re-render them with no simulator.
        let mirrorsCaptures: Bool?

        /// The one target whose raw captures also feed the README artwork and
        /// get mirrored into `AppStoreSimulatorCaptures/`.
        let isPrimary: Bool?

        var size: NSSize { NSSize(width: width, height: height) }
        var acceptedDimensions: String { "\(Int(width))x\(Int(height))" }
        var isIPad: Bool { style == .ipad }
        var isMac: Bool { style == .mac }
    }

    /// 4:5 feed posts: a simpler cousin of the showcase, with the title only
    /// and a bigger screen that runs off the bottom edge.
    struct Instagram: Decodable {
        let directory: String
        let width: CGFloat
        let height: CGFloat
        /// The `id` of the target whose captures are reused. It must use the
        /// `iphone` style, whose showcase corner radius the posts borrow.
        let sourceTarget: String
        /// Screenshot ids, in posting order. Each reuses that screenshot's
        /// title, palette, and `showcaseFilename`.
        let screenshots: [String]

        var size: NSSize { NSSize(width: width, height: height) }
    }

    let app: App
    let screenshots: [Screenshot]
    let instagram: Instagram
    let targets: [Target]
}

struct GenerationError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

func color(_ components: [CGFloat]) throws -> NSColor {
    guard components.count == 3 || components.count == 4 else {
        throw GenerationError(message: "Colors must have 3 or 4 components, got \(components.count).")
    }
    return NSColor(
        calibratedRed: components[0] / 255,
        green: components[1] / 255,
        blue: components[2] / 255,
        alpha: components.count == 4 ? components[3] : 1
    )
}

func gradient(_ value: MarketingCopy.Gradient) throws -> NSGradient? {
    NSGradient(starting: try color(value.top), ending: try color(value.bottom))
}

func warn(_ text: String) {
    FileHandle.standardError.write(Data("warning: \(text)\n".utf8))
}

/// Reports the problem and stops, rather than letting Swift dump a stack trace.
func fail(_ error: Error) -> Never {
    let message = (error as? GenerationError)?.message ?? error.localizedDescription
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

/// `DecodingError.localizedDescription` is "The data couldn't be read because
/// it isn't in the correct format", which tells nobody which key is wrong.
/// Since `style` is now a closed enum, a plain typo in `copy.json` lands here —
/// so the key path and the reason get spelled out instead.
func describe(_ error: DecodingError) -> String {
    func keyPath(_ context: DecodingError.Context) -> String {
        let path = context.codingPath.map { key in
            key.intValue.map { "[\($0)]" } ?? ".\(key.stringValue)"
        }.joined()
        return path.hasPrefix(".") ? String(path.dropFirst()) : path
    }

    switch error {
    case let .dataCorrupted(context):
        return "\(keyPath(context)): \(context.debugDescription)"
    case let .keyNotFound(key, context):
        return "\(keyPath(context)): missing required key \"\(key.stringValue)\"."
    case let .typeMismatch(type, context):
        return "\(keyPath(context)): expected \(type). \(context.debugDescription)"
    case let .valueNotFound(type, context):
        return "\(keyPath(context)): no value for \(type)."
    @unknown default:
        return error.localizedDescription
    }
}

func loadCopy() -> MarketingCopy {
    do {
        guard FileManager.default.fileExists(atPath: copyFile.path) else {
            throw GenerationError(message: "Missing marketing copy at \(copyFile.path). Run from the repository root or set SOUNDVIEW_PROJECT_ROOT.")
        }
        return try JSONDecoder().decode(MarketingCopy.self, from: try Data(contentsOf: copyFile))
    } catch let error as DecodingError {
        fail(GenerationError(message: "\(copyFile.path)\n\n\(describe(error))"))
    } catch {
        fail(error)
    }
}

let copy = loadCopy()

// MARK: - Screenshot selection

/// Which screenshots a target renders, in order. An id that matches nothing is
/// a typo in `copy.json` and stops the run — the same bargain the rest of this
/// script makes, where a loud failure beats a quietly wrong asset.
func resolvedScreenshots(for target: MarketingCopy.Target) throws -> [MarketingCopy.Screenshot] {
    if let ids = target.screenshots {
        return try ids.map { id in
            guard let match = copy.screenshots.first(where: { $0.id == id }) else {
                let known = copy.screenshots.map(\.id).joined(separator: ", ")
                throw GenerationError(message: """
                    Target "\(target.id)" lists screenshot "\(id)", which is not defined.

                    Defined ids: \(known)
                    """)
            }
            return match
        }
    }
    if let limit = target.limit {
        return Array(copy.screenshots.prefix(limit))
    }
    return copy.screenshots
}

// MARK: - Source resolution

/// Resolution order: `$SCREENSHOT_INPUT_DIR`, then fastlane's snapshot output,
/// then the committed captures — device-qualified first, so a target whose
/// sources are mirrored gets its own device rather than the primary's. Fails
/// loudly rather than guessing: a silently wrong screenshot is worse than a
/// failed run.
func sourceURL(for screenshot: MarketingCopy.Screenshot, target: MarketingCopy.Target) throws -> URL {
    var candidates: [URL] = []

    if let override = environment["SCREENSHOT_INPUT_DIR"], !override.isEmpty {
        let root = URL(fileURLWithPath: override, isDirectory: true)
        candidates.append(root.appendingPathComponent("\(target.sourceDevice)-\(screenshot.id).png"))
        candidates.append(root.appendingPathComponent(screenshot.plainFilename))
    }

    candidates.append(fastlaneCaptureRoot.appendingPathComponent("\(target.sourceDevice)-\(screenshot.id).png"))
    candidates.append(committedCaptureRoot.appendingPathComponent("\(target.sourceDevice)-\(screenshot.id).png"))
    candidates.append(committedCaptureRoot.appendingPathComponent(screenshot.plainFilename))

    if let match = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) {
        return match
    }

    let searched = candidates.map { "  - \($0.path)" }.joined(separator: "\n")
    throw GenerationError(message: """
        No capture found for "\(screenshot.id)" on \(target.displayName).

        Looked in:
        \(searched)

        Capture fresh screenshots with `bundle exec fastlane screenshots`.
        """)
}

// MARK: - Drawing primitives

func removeAndCreateDirectory(_ url: URL) throws {
    if FileManager.default.fileExists(atPath: url.path) {
        try FileManager.default.removeItem(at: url)
    }
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
}

/// Copies a raw capture into `AppStoreSimulatorCaptures/`. Committing these is
/// what lets `fastlane marketing` re-render after a copy change with no
/// simulator booted.
func mirrorCapture(from source: URL, as filename: String) throws {
    try FileManager.default.createDirectory(at: committedCaptureRoot, withIntermediateDirectories: true)
    let destination = committedCaptureRoot.appendingPathComponent(filename)
    if FileManager.default.fileExists(atPath: destination.path) {
        try FileManager.default.removeItem(at: destination)
    }
    try FileManager.default.copyItem(at: source, to: destination)
}

func loadImage(_ url: URL) throws -> NSImage {
    guard let image = NSImage(contentsOf: url) else {
        throw GenerationError(message: "Could not load \(url.path)")
    }
    return image
}

func aspectFillRect(source: NSSize, target: NSSize) -> NSRect {
    let scale = max(target.width / source.width, target.height / source.height)
    let width = source.width * scale
    let height = source.height * scale
    return NSRect(
        x: (target.width - width) / 2,
        y: (target.height - height) / 2,
        width: width,
        height: height
    )
}

func rectFromTop(canvas: NSSize, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> NSRect {
    NSRect(x: x, y: canvas.height - y - height, width: width, height: height)
}

/// Returns the height the text actually occupies, so a caller can stack the
/// next element beneath a title that wrapped.
@discardableResult
func drawText(
    _ text: String,
    canvas: NSSize,
    topY: CGFloat,
    width: CGFloat,
    font: NSFont,
    color: NSColor,
    lineHeight: CGFloat,
    alignment: NSTextAlignment = .center
) -> CGFloat {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = alignment
    paragraph.lineSpacing = 0
    paragraph.minimumLineHeight = lineHeight
    paragraph.maximumLineHeight = lineHeight

    let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: paragraph
    ]

    let attributed = NSAttributedString(string: text, attributes: attributes)
    let measured = ceil(attributed.boundingRect(
        with: NSSize(width: width, height: 10_000),
        options: [.usesLineFragmentOrigin, .usesFontLeading]
    ).height)
    // Draw into a slightly taller rect so descenders are never clipped, but
    // report the measured height so the caller can stack the next element.
    let height = max(lineHeight * 2, measured + 20)
    let rect = rectFromTop(
        canvas: canvas,
        x: alignment == .left ? 0 : (canvas.width - width) / 2,
        y: topY,
        width: width,
        height: height
    )
    attributed.draw(in: rect)
    return measured
}

func renderBitmap(size: NSSize, _ draw: () -> Void) throws -> NSBitmapImageRep {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size.width),
        pixelsHigh: Int(size.height),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw GenerationError(message: "Could not create a \(Int(size.width))x\(Int(size.height)) bitmap context")
    }

    bitmap.size = size
    guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        throw GenerationError(message: "Could not create graphics context")
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    draw()
    NSGraphicsContext.restoreGraphicsState()

    return bitmap
}

func savePNG(_ bitmap: NSBitmapImageRep, to url: URL) throws {
    guard let png = bitmap.representation(using: .png, properties: [:]) else {
        throw GenerationError(message: "Could not encode \(url.path)")
    }
    try png.write(to: url)
}

func image(from bitmap: NSBitmapImageRep) -> NSImage {
    let image = NSImage(size: NSSize(width: bitmap.pixelsWide, height: bitmap.pixelsHigh))
    image.addRepresentation(bitmap)
    return image
}

/// Writes a width-constrained copy, so the README pulls a few hundred KB
/// instead of the multi-megabyte upload assets.
func saveScaledCopy(of bitmap: NSBitmapImageRep, width: CGFloat, to url: URL) throws {
    let source = image(from: bitmap)
    let height = (width * CGFloat(bitmap.pixelsHigh) / CGFloat(bitmap.pixelsWide)).rounded()
    let size = NSSize(width: width, height: height)

    let scaled = try renderBitmap(size: size) {
        source.draw(
            in: NSRect(origin: .zero, size: size),
            from: NSRect(origin: .zero, size: source.size),
            operation: .copy,
            fraction: 1
        )
    }
    try savePNG(scaled, to: url)
}

/// The screenshot inset used by every showcase render: rounded rect, drop
/// shadow, hairline highlight.
func drawInsetScreenshot(
    _ source: NSImage,
    in rect: NSRect,
    cornerRadius: CGFloat,
    shadowBlur: CGFloat,
    shadowOffset: CGFloat,
    shadowAlpha: CGFloat = 0.34,
    strokeWidth: CGFloat
) {
    let path = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(shadowAlpha)
    shadow.shadowBlurRadius = shadowBlur
    shadow.shadowOffset = NSSize(width: 0, height: -shadowOffset)
    shadow.set()
    NSColor.black.withAlphaComponent(0.16).setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    path.addClip()
    source.draw(
        in: rect,
        from: NSRect(origin: .zero, size: source.size),
        operation: .sourceOver,
        fraction: 1
    )
    NSGraphicsContext.restoreGraphicsState()

    // SoundView's captures are dark (Pine), so a black hairline would vanish
    // into the screen's own edge; a faint white one separates it from the
    // gradient. (Dyslexify's light captures used black here.)
    NSColor.white.withAlphaComponent(0.14).setStroke()
    path.lineWidth = strokeWidth
    path.stroke()
}

// MARK: - macOS window chrome

/// The Mac frames are composited rather than captured: fastlane's `snapshot`
/// has no macOS path, so the iPad split-view capture — sidebar on the left,
/// reader on the right, controls along the top — is cropped and dressed in a
/// drawn macOS window. It is the same app and the same layout the Mac build
/// puts on screen; what is synthetic is the title bar, and only the title bar.
enum MacWindow {
    /// Everything here is in macOS points against a 1440x900 window, then
    /// multiplied by `pointScale(for:)` — the same trick the iPhone and iPad
    /// styles use with their reference canvases.
    static let referenceWidth: CGFloat = 1440
    static let referenceHeight: CGFloat = 900
    static let titleBarHeight: CGFloat = 44
    static let cornerRadius: CGFloat = 12
    static let trafficLightDiameter: CGFloat = 12
    static let trafficLightInset: CGFloat = 20
    static let trafficLightSpacing: CGFloat = 20
    static let titleFontSize: CGFloat = 13

    /// What is left of the window once the title bar is taken off it. The crop
    /// is made to this ratio once and then serves both the plain and the
    /// showcase render, which is why it is a constant rather than a function of
    /// whatever rect we happen to be drawing into.
    static let contentAspect: CGFloat = referenceWidth / (referenceHeight - titleBarHeight)

    static func pointScale(for width: CGFloat) -> CGFloat { width / referenceWidth }

    static let closeColor = NSColor(calibratedRed: 1.00, green: 0.37, blue: 0.34, alpha: 1)
    static let minimizeColor = NSColor(calibratedRed: 1.00, green: 0.74, blue: 0.18, alpha: 1)
    static let zoomColor = NSColor(calibratedRed: 0.16, green: 0.78, blue: 0.25, alpha: 1)
}

/// Pixel dimensions of a capture. `NSImage.size` reports *points* — a 2x iPad
/// capture says 1032x1376 for a 2064x2752 file, a 3x phone capture says
/// 440x956 — so anything that has to be exact in pixels, like the status-bar
/// inset or the resolution the crop keeps, asks the representation instead.
/// Ratios elsewhere in this file are scale-invariant and can stay in points.
func pixelSize(of image: NSImage) -> NSSize {
    guard let rep = image.representations.first else { return image.size }
    return NSSize(width: rep.pixelsWide, height: rep.pixelsHigh)
}

/// Crops a portrait device capture down to the Mac window's content area: the
/// source status bar comes off the top, then a full-width, top-anchored slice
/// at `MacWindow.contentAspect`. Top-anchored because that is where the
/// sidebar, the toolbar and the opening paragraphs are — the part of the frame
/// that reads as a desktop app.
func macContentImage(from source: NSImage, statusBarInset: CGFloat) throws -> NSImage {
    let aspect = MacWindow.contentAspect
    let pixels = pixelSize(of: source)

    let inset = min(max(statusBarInset, 0), pixels.height - 1)
    let available = pixels.height - inset

    // A portrait capture is bound by its width; the clamp is there so a source
    // that is already wide and short cannot ask for a slice taller than it has.
    var sliceHeight = min(pixels.width / aspect, available)
    let sliceWidth = min(sliceHeight * aspect, pixels.width)
    sliceHeight = sliceWidth / aspect

    // Sized in the source's own pixels. Cropping in points would hand a 2x
    // capture back at 1x and then ask the window to upscale that.
    let size = NSSize(width: sliceWidth.rounded(), height: sliceHeight.rounded())

    // `draw(from:)` reads the image's point space, and it is bottom-left
    // origin, so the top slice starts this far up.
    let pointsPerPixel = NSSize(
        width: source.size.width / pixels.width,
        height: source.size.height / pixels.height
    )
    let slice = NSRect(
        x: (pixels.width - sliceWidth) / 2 * pointsPerPixel.width,
        y: (pixels.height - inset - sliceHeight) * pointsPerPixel.height,
        width: sliceWidth * pointsPerPixel.width,
        height: sliceHeight * pointsPerPixel.height
    )

    let bitmap = try renderBitmap(size: size) {
        source.draw(in: NSRect(origin: .zero, size: size), from: slice, operation: .copy, fraction: 1)
    }
    return image(from: bitmap)
}

/// Samples the capture's own window background so the drawn title bar reads as
/// part of the app instead of a grey strip pasted above it. Averaged over a
/// block in the top-left corner — the margin outside the sidebar — because a
/// single pixel can land on a border or a glyph. Sampling rather than hard
/// coding also means a dark page colour gets a dark title bar for free.
func sampledChromeColor(from source: NSImage) -> NSColor {
    let fallback = NSColor(calibratedWhite: 0.96, alpha: 1)
    guard let cgImage = source.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        return fallback
    }

    let bitmap = NSBitmapImageRep(cgImage: cgImage)
    let blockWidth = max(1, Int(CGFloat(bitmap.pixelsWide) * 0.02))
    let blockHeight = max(1, Int(CGFloat(bitmap.pixelsHigh) * 0.02))

    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var samples: CGFloat = 0

    for x in stride(from: 0, to: blockWidth, by: max(1, blockWidth / 8)) {
        for y in stride(from: 0, to: blockHeight, by: max(1, blockHeight / 8)) {
            guard let pixel = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { continue }
            red += pixel.redComponent
            green += pixel.greenComponent
            blue += pixel.blueComponent
            samples += 1
        }
    }

    guard samples > 0 else { return fallback }
    return NSColor(
        calibratedRed: red / samples,
        green: green / samples,
        blue: blue / samples,
        alpha: 1
    )
}

func isLight(_ color: NSColor) -> Bool {
    guard let rgb = color.usingColorSpace(.deviceRGB) else { return true }
    return 0.2126 * rgb.redComponent + 0.7152 * rgb.greenComponent + 0.0722 * rgb.blueComponent > 0.5
}

/// Draws the window: optional drop shadow, a title bar carrying the traffic
/// lights and the app name, a hairline, then the cropped content beneath it.
/// `rounded` is false for the plain render, where the window fills the frame
/// the way a zoomed window fills a display and has no corners to round.
func drawMacWindow(
    content: NSImage,
    chrome: NSColor,
    in rect: NSRect,
    rounded: Bool,
    shadowBlur: CGFloat = 0,
    shadowOffset: CGFloat = 0,
    shadowAlpha: CGFloat = 0.34
) {
    let pointScale = MacWindow.pointScale(for: rect.width)
    let titleBarHeight = MacWindow.titleBarHeight * pointScale
    let hairline = max(1, pointScale)
    let radius = rounded ? MacWindow.cornerRadius * pointScale : 0
    let outline = rounded
        ? NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        : NSBezierPath(rect: rect)

    if shadowBlur > 0 {
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(shadowAlpha)
        shadow.shadowBlurRadius = shadowBlur
        shadow.shadowOffset = NSSize(width: 0, height: -shadowOffset)
        shadow.set()
        NSColor.black.withAlphaComponent(0.16).setFill()
        outline.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    NSGraphicsContext.saveGraphicsState()
    outline.addClip()

    let titleBar = NSRect(
        x: rect.minX,
        y: rect.maxY - titleBarHeight,
        width: rect.width,
        height: titleBarHeight
    )
    chrome.setFill()
    NSBezierPath(rect: titleBar).fill()

    content.draw(
        in: NSRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - titleBarHeight),
        from: NSRect(origin: .zero, size: content.size),
        operation: .sourceOver,
        fraction: 1
    )

    // Ink for everything on the title bar, chosen from the chrome's own
    // luminance so a dark page colour does not end up with dark-on-dark text.
    let ink = isLight(chrome) ? NSColor.black : NSColor.white

    ink.withAlphaComponent(0.10).setFill()
    NSBezierPath(rect: NSRect(x: rect.minX, y: titleBar.minY, width: rect.width, height: hairline)).fill()

    let diameter = MacWindow.trafficLightDiameter * pointScale
    let centerY = titleBar.midY
    for (index, light) in [MacWindow.closeColor, MacWindow.minimizeColor, MacWindow.zoomColor].enumerated() {
        let centerX = rect.minX
            + (MacWindow.trafficLightInset + MacWindow.trafficLightSpacing * CGFloat(index)) * pointScale
        let circle = NSBezierPath(ovalIn: NSRect(
            x: centerX - diameter / 2,
            y: centerY - diameter / 2,
            width: diameter,
            height: diameter
        ))
        light.setFill()
        circle.fill()
        NSColor.black.withAlphaComponent(0.10).setStroke()
        circle.lineWidth = hairline
        circle.stroke()
    }

    let title = NSAttributedString(
        string: copy.app.name,
        attributes: [
            .font: NSFont.systemFont(ofSize: MacWindow.titleFontSize * pointScale, weight: .semibold),
            .foregroundColor: ink.withAlphaComponent(0.62)
        ]
    )
    let titleSize = title.size()
    title.draw(at: NSPoint(x: rect.midX - titleSize.width / 2, y: centerY - titleSize.height / 2))

    NSGraphicsContext.restoreGraphicsState()

    // The window edge, stroked once the clip is dropped so it is not half eaten
    // by its own path. Skipped when the window fills the frame, where it would
    // just be a dark line down the border of the screenshot.
    if rounded {
        NSColor.black.withAlphaComponent(0.18).setStroke()
        outline.lineWidth = hairline
        outline.stroke()
    }
}

// MARK: - App Store renders

func renderPlain(source: NSImage, target: MarketingCopy.Target, to url: URL) throws {
    // The Mac plain frame is the window filling the display, square-cornered
    // the way a zoomed window is: the same composite as the showcase, minus the
    // gradient, the caption and the shadow.
    if target.isMac {
        let content = try macContentImage(from: source, statusBarInset: target.sourceStatusBarInset ?? 0)
        let chrome = sampledChromeColor(from: content)
        let output = try renderBitmap(size: target.size) {
            drawMacWindow(
                content: content,
                chrome: chrome,
                in: NSRect(origin: .zero, size: target.size),
                rounded: false
            )
        }
        try savePNG(output, to: url)
        return
    }

    let output = try renderBitmap(size: target.size) {
        NSColor.black.setFill()
        NSBezierPath(rect: NSRect(origin: .zero, size: target.size)).fill()
        source.draw(
            in: aspectFillRect(source: source.size, target: target.size),
            from: NSRect(origin: .zero, size: source.size),
            operation: .sourceOver,
            fraction: 1
        )
    }
    try savePNG(output, to: url)
}

/// Layout for one showcase style, written against the reference canvas that
/// style was designed on and then multiplied by a single `scale` derived from
/// the real target size. Another size of an existing style costs one JSON entry
/// and no code; a new style costs one case here.
struct ShowcaseGeometry {
    let reference: NSSize
    let titleTopY: CGFloat
    let titleSize: CGFloat
    let titleWidth: CGFloat
    let titleLineHeight: CGFloat
    let subtitleTopY: CGFloat
    let subtitleSize: CGFloat
    let subtitleWidth: CGFloat
    let subtitleLineHeight: CGFloat
    let insetTopY: CGFloat
    let insetSideMargin: CGFloat
    let insetBottomMargin: CGFloat

    /// iPhone only. The other two styles size the inset to the height that is
    /// left over, because their sources are far wider relative to the canvas.
    let insetFixedWidth: CGFloat?

    let cornerRadius: CGFloat
    let shadowBlur: CGFloat
    let shadowOffset: CGFloat
    let shadowAlpha: CGFloat
    let strokeWidth: CGFloat

    static func forStyle(_ style: MarketingCopy.Style) -> ShowcaseGeometry {
        switch style {
        case .iphone:
            return ShowcaseGeometry(
                reference: NSSize(width: 1320, height: 2868),
                titleTopY: 145, titleSize: 92, titleWidth: 1060, titleLineHeight: 106,
                subtitleTopY: 270, subtitleSize: 44, subtitleWidth: 1040, subtitleLineHeight: 56,
                insetTopY: 505, insetSideMargin: 187, insetBottomMargin: 0,
                insetFixedWidth: 946,
                cornerRadius: 76, shadowBlur: 54, shadowOffset: 22, shadowAlpha: 0.34, strokeWidth: 3
            )
        case .ipad:
            return ShowcaseGeometry(
                reference: NSSize(width: 2064, height: 2752),
                titleTopY: 145, titleSize: 132, titleWidth: 1660, titleLineHeight: 150,
                subtitleTopY: 325, subtitleSize: 62, subtitleWidth: 1580, subtitleLineHeight: 78,
                insetTopY: 515, insetSideMargin: 180, insetBottomMargin: 220,
                insetFixedWidth: nil,
                cornerRadius: 74, shadowBlur: 70, shadowOffset: 28, shadowAlpha: 0.32, strokeWidth: 4
            )
        case .mac:
            // The only landscape style, so the caption block is wider and
            // shallower and the window gets most of the frame beneath it.
            return ShowcaseGeometry(
                reference: NSSize(width: 2880, height: 1800),
                titleTopY: 116, titleSize: 116, titleWidth: 2300, titleLineHeight: 134,
                subtitleTopY: 288, subtitleSize: 58, subtitleWidth: 2100, subtitleLineHeight: 74,
                insetTopY: 430, insetSideMargin: 300, insetBottomMargin: 150,
                insetFixedWidth: nil,
                cornerRadius: 0, shadowBlur: 64, shadowOffset: 26, shadowAlpha: 0.36, strokeWidth: 0
            )
        }
    }
}

@discardableResult
func renderShowcase(
    source: NSImage,
    item: MarketingCopy.Screenshot,
    target: MarketingCopy.Target,
    to url: URL
) throws -> NSBitmapImageRep {
    let canvas = target.size
    let titleColor = try color(item.titleColor)
    let subtitleColor = try color(item.subtitleColor)
    let background = try gradient(item.gradient)

    let geometry = ShowcaseGeometry.forStyle(target.style)
    let scale = min(canvas.width / geometry.reference.width, canvas.height / geometry.reference.height)

    // The Mac style does not inset the capture itself but a window drawn around
    // a crop of it, so the crop and its title-bar colour are prepared up front —
    // `renderBitmap`'s drawing closure cannot throw.
    let macContent = target.isMac
        ? try macContentImage(from: source, statusBarInset: target.sourceStatusBarInset ?? 0)
        : nil
    let macChrome = macContent.map(sampledChromeColor(from:))

    // What is being inset: the capture at its own aspect, or, for the Mac
    // style, a window at the target's own 16:10.
    let insetAspect = target.isMac
        ? target.width / target.height
        : source.size.width / source.size.height

    let output = try renderBitmap(size: canvas) {
        background?.draw(in: NSRect(origin: .zero, size: canvas), angle: -90)

        let titleHeight = drawText(
            item.title,
            canvas: canvas,
            topY: geometry.titleTopY * scale,
            width: geometry.titleWidth * scale,
            font: NSFont.systemFont(ofSize: geometry.titleSize * scale, weight: .black),
            color: titleColor,
            lineHeight: geometry.titleLineHeight * scale
        )
        // The layout assumes a one-line title. If one wraps, push the subtitle
        // down by the extra lines rather than drawing the two on top of each
        // other; keep titles short enough that this stays the exception.
        // Counted in whole lines: the measured height of one line lands a
        // fraction above the line height once scaled, which is not a wrap.
        let titleLineHeight = geometry.titleLineHeight * scale
        let titleLines = max(1, (titleHeight / titleLineHeight).rounded())
        let titleOverflow = (titleLines - 1) * titleLineHeight
        if titleOverflow > 0 {
            print("warning: \"\(item.title)\" wraps on \(target.displayName); consider a shorter title.")
        }
        drawText(
            item.subtitle,
            canvas: canvas,
            topY: geometry.subtitleTopY * scale + titleOverflow,
            width: geometry.subtitleWidth * scale,
            font: NSFont.systemFont(ofSize: geometry.subtitleSize * scale, weight: .semibold),
            color: subtitleColor,
            lineHeight: geometry.subtitleLineHeight * scale
        )

        // iPhone captures are tall enough that a fixed width fills the canvas.
        // An iPad capture is nearly 4:3 and a Mac window is landscape, so both
        // size the inset to the height that is left instead, or the lower part
        // of the frame ends up empty.
        let width: CGFloat
        if let fixed = geometry.insetFixedWidth {
            width = fixed * scale
        } else {
            let available = canvas.height - (geometry.insetTopY + geometry.insetBottomMargin) * scale
            width = min(canvas.width - 2 * geometry.insetSideMargin * scale, available * insetAspect)
        }
        let height = width / insetAspect
        let rect = rectFromTop(
            canvas: canvas,
            x: (canvas.width - width) / 2,
            y: geometry.insetTopY * scale,
            width: width,
            height: height
        )

        if let macContent, let macChrome {
            drawMacWindow(
                content: macContent,
                chrome: macChrome,
                in: rect,
                rounded: true,
                shadowBlur: geometry.shadowBlur * scale,
                shadowOffset: geometry.shadowOffset * scale,
                shadowAlpha: geometry.shadowAlpha
            )
        } else {
            drawInsetScreenshot(
                source,
                in: rect,
                cornerRadius: geometry.cornerRadius * scale,
                shadowBlur: geometry.shadowBlur * scale,
                shadowOffset: geometry.shadowOffset * scale,
                shadowAlpha: geometry.shadowAlpha,
                strokeWidth: geometry.strokeWidth * scale
            )
        }
    }

    try savePNG(output, to: url)
    return output
}

// MARK: - Instagram posts

/// A simpler cousin of the showcase: one large title, no subtitle, and a big
/// screen that runs off the bottom edge so the canvas reads as a banner.
/// Geometry is designed on the 1080-wide 4:5 canvas and scales with its width.
func renderInstagramPost(
    source: NSImage,
    item: MarketingCopy.Screenshot,
    frameCorner: CGFloat,
    canvas: NSSize,
    to url: URL
) throws {
    let scale = canvas.width / 1080
    func s(_ value: CGFloat) -> CGFloat { value * scale }
    let titleColor = try color(item.titleColor)
    let background = try gradient(item.gradient)
    let aspect = source.size.width / source.size.height

    let output = try renderBitmap(size: canvas) {
        background?.draw(in: NSRect(origin: .zero, size: canvas), angle: -90)

        let titleTop = s(88)
        let titleHeight = drawText(
            item.title,
            canvas: canvas,
            topY: titleTop,
            width: canvas.width * 0.86,
            font: NSFont.systemFont(ofSize: s(88), weight: .black),
            color: titleColor,
            lineHeight: s(100)
        )

        // Sized by width only, so the frame is deliberately taller than what
        // is left of the canvas: the bottom edge does the cropping.
        let width = canvas.width * instagramFrameWidth
        let rect = rectFromTop(
            canvas: canvas,
            x: (canvas.width - width) / 2,
            y: titleTop + titleHeight + s(60),
            width: width,
            height: width / aspect
        )
        drawInsetScreenshot(
            source,
            in: rect,
            cornerRadius: width * frameCorner,
            shadowBlur: s(48),
            shadowOffset: s(18),
            shadowAlpha: 0.30,
            strokeWidth: s(3)
        )
    }
    try savePNG(output, to: url)
}

/// Fraction of the canvas width the screen takes. It sets how much of each
/// capture shows above the bottom edge; see docs/SCREENSHOTS.md#instagram
/// before changing it.
let instagramFrameWidth: CGFloat = 0.64

/// Renders every post, or none: all captures are resolved before the folder is
/// wiped, so a missing capture leaves the previous posts in place.
func renderInstagram(sourceTarget: MarketingCopy.Target, to directory: URL) throws {
    let config = copy.instagram
    let items = try config.screenshots.map { id in
        guard let item = copy.screenshots.first(where: { $0.id == id }) else {
            let known = copy.screenshots.map(\.id).joined(separator: ", ")
            throw GenerationError(message: """
                `instagram.screenshots` lists "\(id)", which is not defined.

                Defined ids: \(known)
                """)
        }
        return item
    }

    var posts: [(NSImage, MarketingCopy.Screenshot)] = []
    for item in items {
        guard let url = try? sourceURL(for: item, target: sourceTarget) else {
            warn("Instagram posts in \(directory.path) were not regenerated: no \(sourceTarget.displayName) capture for \"\(item.id)\".")
            return
        }
        posts.append((try loadImage(url), item))
    }

    // The posts borrow the iPhone showcase's corner, as a fraction of the
    // screen's width, so the two always match.
    let geometry = ShowcaseGeometry.forStyle(.iphone)
    let frameCorner = geometry.cornerRadius / (geometry.insetFixedWidth ?? geometry.reference.width)

    try removeAndCreateDirectory(directory)
    for (image, item) in posts {
        try renderInstagramPost(
            source: image,
            item: item,
            frameCorner: frameCorner,
            canvas: config.size,
            to: directory.appendingPathComponent(item.showcaseFilename)
        )
    }

    let size = "\(Int(config.width))x\(Int(config.height))"
    let files = posts.map { "- `\($0.1.showcaseFilename)` — \($0.1.title)" }.joined(separator: "\n")
    let readme = """
    # \(copy.app.name) Instagram Posts

    Generated from the \(sourceTarget.displayName) captures.

    **This directory is generated — do not edit it by hand.** Every run replaces
    its entire contents. Titles and palettes come from `screenshots` in
    `Marketing/copy.json`; the post list lives in its `instagram` section.

    \(posts.count) feed posts at `\(size)` (4:5 portrait), in posting order:

    \(files)

    Re-render with `bundle exec fastlane marketing`.

    """
    try readme.write(to: directory.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)
    print("Generated \(posts.count) Instagram post(s) at \(size) in \(directory.path)")
}

// MARK: - README artwork

func renderHero(sources: [NSImage], to url: URL) throws {
    let canvas = NSSize(width: 2400, height: 1000)
    let background = try gradient(copy.app.heroGradient)
    let titleColor = try color(copy.app.heroTitleColor)
    let subtitleColor = try color(copy.app.heroSubtitleColor)
    let metaColor = try color(copy.app.heroMetaColor)
    let iconURL = projectRoot.appendingPathComponent(appIconPath)
    let icon = FileManager.default.fileExists(atPath: iconURL.path) ? try loadImage(iconURL) : nil

    let output = try renderBitmap(size: canvas) {
        background?.draw(in: NSRect(origin: .zero, size: canvas), angle: -90)

        let leftMargin: CGFloat = 150

        if let icon {
            let iconRect = rectFromTop(canvas: canvas, x: leftMargin, y: 250, width: 190, height: 190)
            let iconPath = NSBezierPath(roundedRect: iconRect, xRadius: 42, yRadius: 42)
            NSGraphicsContext.saveGraphicsState()
            iconPath.addClip()
            icon.draw(
                in: iconRect,
                from: NSRect(origin: .zero, size: icon.size),
                operation: .sourceOver,
                fraction: 1
            )
            NSGraphicsContext.restoreGraphicsState()
        }

        let textRect = rectFromTop(canvas: canvas, x: leftMargin, y: 480, width: 1100, height: 190)
        NSAttributedString(
            string: copy.app.name,
            attributes: [
                .font: NSFont.systemFont(ofSize: 130, weight: .black),
                .foregroundColor: titleColor
            ]
        ).draw(in: textRect)

        let taglineRect = rectFromTop(canvas: canvas, x: leftMargin, y: 650, width: 1000, height: 170)
        let taglineParagraph = NSMutableParagraphStyle()
        taglineParagraph.lineSpacing = 8
        NSAttributedString(
            string: copy.app.tagline,
            attributes: [
                .font: NSFont.systemFont(ofSize: 54, weight: .medium),
                .foregroundColor: subtitleColor,
                .paragraphStyle: taglineParagraph
            ]
        ).draw(in: taglineRect)

        let metaRect = rectFromTop(canvas: canvas, x: leftMargin, y: 765, width: 1050, height: 60)
        NSAttributedString(
            string: copy.app.heroMeta,
            attributes: [
                .font: NSFont.systemFont(ofSize: 30, weight: .semibold),
                .foregroundColor: metaColor
            ]
        ).draw(in: metaRect)

        // Screenshots stepped across the right-hand side.
        let phoneWidth: CGFloat = 340
        let spacing: CGFloat = 375
        let startX: CGFloat = 1290
        for (index, source) in sources.prefix(3).enumerated() {
            let height = phoneWidth * source.size.height / source.size.width
            let stagger = CGFloat(index) * 34
            let rect = rectFromTop(
                canvas: canvas,
                x: startX + CGFloat(index) * spacing,
                y: 116 + stagger,
                width: phoneWidth,
                height: height
            )
            drawInsetScreenshot(
                source,
                in: rect,
                cornerRadius: 30,
                shadowBlur: 34,
                shadowOffset: 14,
                strokeWidth: 2
            )
        }
    }

    try savePNG(output, to: url)
}

func copyAppIcon(to directory: URL, filename: String, width: CGFloat?) throws {
    let source = projectRoot.appendingPathComponent(appIconPath)
    guard FileManager.default.fileExists(atPath: source.path) else {
        // The hero already falls back to the wordmark; the icon files are optional.
        print("No app icon at \(source.path); skipping \(filename). Run `make app-icon`.")
        return
    }

    let destination = directory.appendingPathComponent(filename)

    guard let width else {
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: source, to: destination)
        return
    }

    let icon = try loadImage(source)
    let size = NSSize(width: width, height: width)
    let scaled = try renderBitmap(size: size) {
        icon.draw(
            in: NSRect(origin: .zero, size: size),
            from: NSRect(origin: .zero, size: icon.size),
            operation: .copy,
            fraction: 1
        )
    }
    try savePNG(scaled, to: destination)
}

// MARK: - Generated inventory

/// Rewrites the notice inside the generated directory, where someone about to
/// edit a file will actually see it.
func writeReadme(sourceDescription: String) throws {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"
    formatter.timeZone = TimeZone(identifier: "UTC")

    let inventory = copy.targets.map { target -> String in
        var lines: [String] = []
        // The count is only worth stating where a target renders a subset.
        let rendered = (try? resolvedScreenshots(for: target))?.count ?? copy.screenshots.count
        let count = rendered == copy.screenshots.count ? "" : " (\(rendered) images)"
        if let plain = target.plainDirectory {
            lines.append("- `\(plain)/`: exact-size, upload-ready screenshots at `\(target.acceptedDimensions)`\(count).")
        }
        lines.append("- `\(target.showcaseDirectory)/`: captioned screenshots at `\(target.acceptedDimensions)`\(count).")
        return lines.joined(separator: "\n")
    }.joined(separator: "\n")

    let accepted = copy.targets
        .map { "`\($0.acceptedDimensions)` for \($0.displayName) displays" }
        .joined(separator: ", ")

    let readme = """
    # SoundView Marketing Assets

    Generated from \(sourceDescription) on \(formatter.string(from: Date())).

    These are marketing images at App Store image sizes. SoundView is **not**
    distributed on the App Store: the bundled Demucs weights are CC-BY-NC 4.0
    (see `NOTICE.md`). Use them for the README, releases and social posts.

    **This directory is generated — do not edit it by hand.** Every run replaces
    its entire contents. Captions and palettes live in `Marketing/copy.json`.

    ## Contents

    - `AppIcon-1024.png`: the placeholder app icon (`scripts/generate_app_icon.swift`).
    \(inventory)

    ## Refreshing

    ```sh
    bundle exec fastlane screenshots   # capture on every device, then render
    bundle exec fastlane marketing     # re-render from existing captures
    ```

    Sizes match the App Store's accepted dimensions: \(accepted).

    """
    try readme.write(to: outputRoot.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)
}

// MARK: - Main

func generate() throws {
    // Checked before anything is wiped, so a typo never costs the old output.
    guard let instagramTarget = copy.targets.first(where: { $0.id == copy.instagram.sourceTarget }) else {
        let known = copy.targets.map(\.id).joined(separator: ", ")
        throw GenerationError(message: "`instagram.sourceTarget` \"\(copy.instagram.sourceTarget)\" is not a target id in Marketing/copy.json. Target ids: \(known)")
    }
    guard instagramTarget.style == .iphone else {
        throw GenerationError(message: "`instagram.sourceTarget` \"\(instagramTarget.id)\" must be an iphone-style target; the post layout is designed around a phone screen.")
    }

    let usingFastlaneCaptures = FileManager.default.fileExists(atPath: fastlaneCaptureRoot.path)
    let sourceDescription = usingFastlaneCaptures
        ? "fastlane snapshot captures in `fastlane/screenshots/en-US`"
        : "committed captures in `AppStoreSimulatorCaptures`"

    try removeAndCreateDirectory(outputRoot)
    try removeAndCreateDirectory(docsAssetRoot)

    var heroSources: [NSImage] = []
    var featureBitmaps: [(String, NSBitmapImageRep)] = []

    for target in copy.targets {
        let showcaseDirectory = outputRoot.appendingPathComponent(target.showcaseDirectory, isDirectory: true)
        try FileManager.default.createDirectory(at: showcaseDirectory, withIntermediateDirectories: true)

        var plainDirectory: URL?
        if let plain = target.plainDirectory {
            let directory = outputRoot.appendingPathComponent(plain, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            plainDirectory = directory
        }

        let items = try resolvedScreenshots(for: target)

        for item in items {
            let inputURL = try sourceURL(for: item, target: target)
            let source = try loadImage(inputURL)

            if let plainDirectory {
                try renderPlain(
                    source: source,
                    target: target,
                    to: plainDirectory.appendingPathComponent(item.plainFilename)
                )
            }

            let showcase = try renderShowcase(
                source: source,
                item: item,
                target: target,
                to: showcaseDirectory.appendingPathComponent(item.showcaseFilename)
            )

            // The primary target does double duty: it renders its own assets
            // and it sources the README artwork.
            if target.isPrimary == true {
                heroSources.append(source)
                featureBitmaps.append((item.id, showcase))
            }

            // The primary target keeps the bare `<id>.png` name it has always
            // been mirrored under.
            if usingFastlaneCaptures, target.isPrimary == true {
                try mirrorCapture(from: inputURL, as: item.plainFilename)
            }
        }

        // Everything else is mirrored device-qualified, so an offline re-render
        // hands the Mac composite the iPad capture it was cropped against
        // rather than a phone frame. The whole set goes across, not just the
        // frames this target captions, so what ends up committed does not move
        // when a target's `screenshots` list changes.
        if usingFastlaneCaptures, target.mirrorsCaptures == true {
            for item in copy.screenshots {
                let capture = fastlaneCaptureRoot
                    .appendingPathComponent("\(target.sourceDevice)-\(item.id).png")
                guard FileManager.default.fileExists(atPath: capture.path) else { continue }
                try mirrorCapture(from: capture, as: "\(target.sourceDevice)-\(item.plainFilename)")
            }
        }

        print("Rendered \(items.count) screenshot(s) for \(target.displayName) at \(target.acceptedDimensions)")
    }

    guard !heroSources.isEmpty else {
        throw GenerationError(message: "No target is marked `isPrimary`, so there is no source for README artwork.")
    }

    try copyAppIcon(to: outputRoot, filename: "AppIcon-1024.png", width: nil)
    try writeReadme(sourceDescription: sourceDescription)

    try renderHero(sources: heroSources, to: docsAssetRoot.appendingPathComponent("hero.png"))
    try copyAppIcon(to: docsAssetRoot, filename: "app-icon.png", width: 256)
    for (index, entry) in featureBitmaps.enumerated() {
        let filename = String(format: "feature-%02d.png", index + 1)
        try saveScaledCopy(of: entry.1, width: 620, to: docsAssetRoot.appendingPathComponent(filename))
    }

    let instagramRoot = resolvedDirectory(environment["INSTAGRAM_OUTPUT_DIR"], default: copy.instagram.directory)
    try renderInstagram(sourceTarget: instagramTarget, to: instagramRoot)

    print("Generated marketing assets in \(outputRoot.path)")
    print("Generated README artwork in \(docsAssetRoot.path)")
}

do {
    try generate()
} catch {
    fail(error)
}
