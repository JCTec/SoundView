#!/usr/bin/env swift
//
// Draws SoundView's PLACEHOLDER app icon: five rounded stem bars, one per
// lane colour, on a Pine gradient. Replace it with real artwork when there is
// some (docs/RELEASE.md, "App icon artwork").
//
//     swift scripts/generate_app_icon.swift      (or: make app-icon)
//
// Writes:
//   SoundView/Resources/Assets.xcassets/AppIcon.appiconset/  iOS 1024 + macOS 16…1024
//   Marketing/AppIcon-1024.png                                 for the marketing renderer
//
// Run from the repository root, or set SOUNDVIEW_PROJECT_ROOT.

import AppKit
import Foundation

struct IconError: Error, CustomStringConvertible {
    let description: String
}

let environment = ProcessInfo.processInfo.environment
let root = URL(
    fileURLWithPath: environment["SOUNDVIEW_PROJECT_ROOT"] ?? FileManager.default.currentDirectoryPath,
    isDirectory: true
)
let catalog = root.appendingPathComponent("SoundView/Resources/Assets.xcassets", isDirectory: true)
let iconSet = catalog.appendingPathComponent("AppIcon.appiconset", isDirectory: true)
let marketingIcon = root.appendingPathComponent("Marketing/AppIcon-1024.png")

// MARK: - Palette (mirrors the app; keep in step by hand)

/// `SVPalette.pine950` / `pine900` (SoundView/DesignSystem/Atoms/Palette.swift).
let pine950 = NSColor(srgbRed: 0x0B / 255, green: 0x10 / 255, blue: 0x0C / 255, alpha: 1)
let pine900 = NSColor(srgbRed: 0x15 / 255, green: 0x1C / 255, blue: 0x16 / 255, alpha: 1)

/// Lane colour `n`, the same formula as `LaneColorMath` (SoundView/Math/LaneColorMath.swift):
/// Fern hue 150° stepped by the golden angle, skipping the red band, at the
/// standard tone (S 0.45, B 0.75).
func laneColor(_ index: Int) -> NSColor {
    func inRedBand(_ hue: Double) -> Bool { hue >= 345 || hue <= 20 }
    var hue = (150 + Double(index) * 137.508).truncatingRemainder(dividingBy: 360)
    var guardCounter = 0
    while inRedBand(hue), guardCounter < 12 {
        hue = (hue + 137.508).truncatingRemainder(dividingBy: 360)
        guardCounter += 1
    }
    return NSColor(hue: hue / 360, saturation: 0.45, brightness: 0.75, alpha: 1)
}

// MARK: - Drawing

/// Bar heights as a fraction of the artwork box: a stem-shaped silhouette,
/// tallest in the middle (vocals, drums, bass, guitar, keys).
let barHeights: [CGFloat] = [0.46, 0.78, 1.0, 0.64, 0.38]

/// Draws the artwork into `box` (the full canvas on iOS, the rounded tile on macOS).
func drawArtwork(in box: NSRect) {
    let gradient = NSGradient(starting: pine900, ending: pine950)
    gradient?.draw(in: box, angle: -90)

    let count = CGFloat(barHeights.count)
    let artWidth = box.width * 0.62
    let barWidth = artWidth / (count + (count - 1) * 0.55)
    let gap = barWidth * 0.55
    let maxHeight = box.height * 0.56
    var x = box.midX - artWidth / 2
    for (index, fraction) in barHeights.enumerated() {
        let height = maxHeight * fraction
        let bar = NSRect(x: x, y: box.midY - height / 2, width: barWidth, height: height)
        laneColor(index).setFill()
        NSBezierPath(roundedRect: bar, xRadius: barWidth / 2, yRadius: barWidth / 2).fill()
        x += barWidth + gap
    }
}

func render(pixels: Int, alpha: Bool, _ draw: (NSRect) -> Void) throws -> NSBitmapImageRep {
    // Core Graphics, not NSBitmapImageRep, so the iOS icon can be truly opaque
    // (no alpha channel at all), as app icons expect.
    let info = alpha ? CGImageAlphaInfo.premultipliedLast : CGImageAlphaInfo.noneSkipLast
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let cgContext = CGContext(
              data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
              bytesPerRow: 0, space: space, bitmapInfo: info.rawValue
          ) else {
        throw IconError(description: "Could not create a \(pixels) px bitmap")
    }
    let canvas = NSRect(x: 0, y: 0, width: pixels, height: pixels)
    let context = NSGraphicsContext(cgContext: cgContext, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    draw(canvas)
    NSGraphicsContext.restoreGraphicsState()
    guard let image = cgContext.makeImage() else {
        throw IconError(description: "Could not finish the \(pixels) px bitmap")
    }
    return NSBitmapImageRep(cgImage: image)
}

/// iOS: opaque and full-bleed; the system applies the mask.
func iOSIcon() throws -> NSBitmapImageRep {
    try render(pixels: 1024, alpha: false) { canvas in drawArtwork(in: canvas) }
}

/// macOS: the artwork on a rounded tile, inset on the 1024 grid (824 pt tile,
/// ~185 pt corners) with a soft shadow, as macOS icons draw their own shape.
func macIcon(pixels: Int) throws -> NSBitmapImageRep {
    try render(pixels: pixels, alpha: true) { canvas in
        let scale = canvas.width / 1024
        let tile = canvas.insetBy(dx: 100 * scale, dy: 100 * scale)
        let radius = 185 * scale
        let shape = NSBezierPath(roundedRect: tile, xRadius: radius, yRadius: radius)

        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
        shadow.shadowBlurRadius = 24 * scale
        shadow.shadowOffset = NSSize(width: 0, height: -10 * scale)
        shadow.set()
        pine950.setFill()
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()

        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        drawArtwork(in: tile)
        NSGraphicsContext.restoreGraphicsState()
    }
}

func save(_ bitmap: NSBitmapImageRep, to url: URL) throws {
    guard let png = bitmap.representation(using: .png, properties: [:]) else {
        throw IconError(description: "Could not encode \(url.lastPathComponent)")
    }
    try png.write(to: url)
}

// MARK: - Asset catalog

struct MacSlot {
    let points: Int
    let scale: Int
    var pixels: Int { points * scale }
    var filename: String { "AppIcon-mac-\(points)@\(scale)x.png" }
}

let macSlots = [16, 32, 128, 256, 512].flatMap { points in
    [MacSlot(points: points, scale: 1), MacSlot(points: points, scale: 2)]
}

func contentsJSON() -> String {
    var images = [
        #"    { "filename" : "AppIcon-iOS-1024.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" }"#
    ]
    images += macSlots.map { slot in
        let size = "\(slot.points)x\(slot.points)"
        return #"    { "filename" : "\#(slot.filename)", "idiom" : "mac", "scale" : "\#(slot.scale)x", "size" : "\#(size)" }"#
    }
    return """
    {
      "images" : [
    \(images.joined(separator: ",\n"))
      ],
      "info" : { "author" : "xcode", "version" : 1 }
    }

    """
}

do {
    let fileManager = FileManager.default
    try fileManager.createDirectory(at: iconSet, withIntermediateDirectories: true)
    try fileManager.createDirectory(at: marketingIcon.deletingLastPathComponent(), withIntermediateDirectories: true)

    try #"{ "info" : { "author" : "xcode", "version" : 1 } }"#.appending("\n")
        .write(to: catalog.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

    let iOS = try iOSIcon()
    try save(iOS, to: iconSet.appendingPathComponent("AppIcon-iOS-1024.png"))
    try save(iOS, to: marketingIcon)

    for slot in macSlots {
        try save(try macIcon(pixels: slot.pixels), to: iconSet.appendingPathComponent(slot.filename))
    }
    try contentsJSON().write(to: iconSet.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

    print("Placeholder app icon written to \(iconSet.path) and \(marketingIcon.path)")
} catch {
    FileHandle.standardError.write(Data("generate_app_icon: \(error)\n".utf8))
    exit(1)
}
