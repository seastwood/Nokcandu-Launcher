#!/usr/bin/env swift
// Renders the app's PNG icons from Resources/AppIcon.svg with macOS's own SVG support (no extra tools):
//   AppIcon.png                     1024×1024, the tile and artwork (build-app.sh makes AppIcon.icns from it)
//   AppIcon-transparent.png         1024×1024, the artwork without the tile, filling the canvas
//   AppIcon-avatar-transparent.png  1024×1024, the same with room for a round crop (GitHub avatar)
//   MenuBarIcon.png                 35×36, the artwork without the tile, cropped to its edges (shown at 18 pt)
// Run from anywhere: swift Tools/dev/render-icons.swift
// The tile is the SVG's two <rect> elements. If the artwork's outline changes, update `artBox` (its edges in the
// 1024-unit SVG) so the transparent versions stay centred.
import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../..").standardized
let resources = root.appendingPathComponent("Resources")
let svg = try String(contentsOf: resources.appendingPathComponent("AppIcon.svg"), encoding: .utf8)
let artBox = (x: 185.0, y: 165.0, width: 638.0, height: 646.0)

func replacing(_ s: String, _ pattern: String, with template: String) -> String {
    let re = try! NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])
    let out = re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
    precondition(out != s, "AppIcon.svg no longer matches \(pattern)")
    return out
}

let artwork = replacing(svg, "<rect [^>]*/>", with: "")

/// The artwork centred on the canvas, its box `fill` of the canvas tall.
func centred(fill: Double) -> String {
    let scale = 1024 * fill / artBox.height
    let cx = artBox.x + artBox.width / 2, cy = artBox.y + artBox.height / 2
    let opened = replacing(artwork, "</defs>", with: "</defs><g transform=\"translate(512,512) scale(\(scale)) translate(\(-cx),\(-cy))\">")
    return replacing(opened, "</svg>\\s*$", with: "</g></svg>\n")
}

let cropped = replacing(replacing(artwork, "viewBox=\"0 0 1024 1024\"",
                                  with: "viewBox=\"\(artBox.x) \(artBox.y) \(artBox.width) \(artBox.height)\""),
                        "width=\"1024\" height=\"1024\"", with: "width=\"\(artBox.width)\" height=\"\(artBox.height)\"")

func render(_ source: String, to name: String, width: Int, height: Int) throws {
    guard let image = NSImage(data: Data(source.utf8)) else { fatalError("macOS could not read the SVG for \(name)") }
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    image.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: resources.appendingPathComponent(name))
    print("wrote Resources/\(name) (\(width)×\(height))")
}

try render(svg, to: "AppIcon.png", width: 1024, height: 1024)
try render(centred(fill: 949.0 / 1024), to: "AppIcon-transparent.png", width: 1024, height: 1024)
try render(centred(fill: 740.0 / 1024), to: "AppIcon-avatar-transparent.png", width: 1024, height: 1024)
try render(cropped, to: "MenuBarIcon.png", width: 35, height: 36)
