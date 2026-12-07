#!/usr/bin/env swift
//
// Finds the Dock sizes for which a maximized terminal window fits a whole
// number of rows, so there is no gap below the last row (e.g. under the
// Zellij status bar).
//
// Supports Alacritty (the default) and the Zellij terminal, selected with
// `--terminal`. Font family, style, and size default to the terminal's values
// from `.chezmoidata/fonts.yaml` (terminal config + the terminal's overrides).
//
// Usage: dock-size-for-font.swift [--terminal alacritty|zellij]
//                                 [--family NAME] [--style NAME] [--size PT]
//                                 [--line-height MULTIPLIER]
//                                 [--dock-min SIZE] [--dock-max SIZE]
//                                 [--dock-prefer SIZE] [--title-bar PT]
//
// `--line-height` is the Zellij terminal's `line_height` (defaults to 1.0).
//
// The suggested Dock size is the aligned one closest to `--dock-prefer`
// (defaults to the current Dock size), within `--dock-min` (32) and
// `--dock-max` (64, the macOS default). Ties go to the smaller size.
//
// Assumptions:
//   - Cell and title bar heights differ per terminal, so other terminals
//     may not align; see `Terminal` below to add another.
//   - Window fills the visible area of the main screen, with no padding or
//     font offset.
//   - Title bar height is the terminal's default. Use `--title-bar` if the
//     row count below doesn't match `stty size` (outside Zellij).
//   - Dock is visible at the bottom, and its height is `tilesize` plus a
//     constant (measured from the current Dock).

import AppKit
import CoreText

func fail(_ message: String) -> Never {
    FileHandle.standardError.write("error: \(message)\n".data(using: .utf8)!)
    exit(1)
}

// Terminal
// ----------------
// Everything specific to a terminal app lives here. To support another one,
// add a `Terminal` value to `terminals`.

struct Terminal {
    let name: String
    /// Key under `fonts.config.terminal.overrides` in the chezmoi data.
    let overridesKey: String
    /// Default title bar height, in points.
    let titleBarHeight: Double
    /// Whether the terminal has a line height multiplier.
    let hasLineHeight: Bool
    /// Cell height in pixels, for a font loaded at `size * scale` pixels and
    /// a line height multiplier.
    let cellHeight: (CTFont, Double) -> Int
}

/// Big-endian integer from a font table.
func tableValue(_ font: CTFont, _ tag: CTFontTableTag, offset: Int, signed: Bool = true) -> Int? {
    guard let table = CTFontCopyTable(font, tag, []) as Data?, table.count >= offset + 2 else { return nil }
    let raw = UInt16(table[offset]) << 8 | UInt16(table[offset + 1])
    return signed ? Int(Int16(bitPattern: raw)) : Int(raw)
}

let alacritty = Terminal(
    name: "Alacritty",
    overridesKey: "alacritty",
    // With `decorations = "Full"`. AppKit can't be asked: it reports 32 pt on
    // macOS 26, but Alacritty 0.17 is built against an older SDK and still
    // gets 28 pt.
    titleBarHeight: 28,
    hasLineHeight: false,
    // Same as crossfont on macOS: rounded ascent + descent + leading.
    cellHeight: { font, _ in
        Int(
            CTFontGetAscent(font).rounded() + CTFontGetDescent(font).rounded()
                + CTFontGetLeading(font).rounded())
    }
)

let zellij = Terminal(
    name: "Zellij",
    overridesKey: "zellij",
    // With `window_decorations true`. Zellij 0.46 is built against the
    // macOS 26 SDK, so it gets the taller title bar.
    titleBarHeight: 32,
    hasLineHeight: true,
    // Same as zellij-terminal: ascent + descent + leading in font units
    // (OS/2 typographic metrics when the font asks for them, else hhea),
    // scaled and rounded once, then multiplied by `line_height`.
    cellHeight: { font, lineHeight in
        guard let unitsPerEm = tableValue(font, CTFontTableTag(kCTFontTableHead), offset: 18, signed: false),
            unitsPerEm > 0
        else { fail("unable to read font metrics") }
        let os2 = CTFontTableTag(kCTFontTableOS2)
        let hhea = CTFontTableTag(kCTFontTableHhea)
        var units: [Int?] = []
        let useTypoMetrics = (tableValue(font, os2, offset: 62, signed: false) ?? 0) & 0x80 != 0
        if useTypoMetrics, let ascent = tableValue(font, os2, offset: 68), ascent != 0 {
            units = [ascent, tableValue(font, os2, offset: 70).map { -$0 }, tableValue(font, os2, offset: 72)]
        } else {
            units = [tableValue(font, hhea, offset: 4), tableValue(font, hhea, offset: 6).map { -$0 }, tableValue(font, hhea, offset: 8)]
        }
        let factor = Float(CTFontGetSize(font)) / Float(unitsPerEm)
        let natural = max(units.reduce(Float(0)) { $0 + Float($1 ?? 0) * factor }.rounded(), 1)
        return Int(lineHeight == 1 ? natural : max((natural * Float(lineHeight)).rounded(), 1))
    }
)

let terminals = ["alacritty": alacritty, "zellij": zellij]

// Arguments
// ----------------

var family: String?
var style: String?
var size: Double?
var minTile = 32
var maxTile = 64
var preferTile: Int?
var terminal = alacritty
var lineHeightOption: Double?
var titleBarOption: Double?
let usage = """
    Usage: dock-size-for-font.swift [--terminal alacritty|zellij]
                                    [--family NAME] [--style NAME] [--size PT]
                                    [--line-height MULTIPLIER]
                                    [--dock-min SIZE] [--dock-max SIZE]
                                    [--dock-prefer SIZE] [--title-bar PT]
    """

func dockSize(_ value: String) -> Int {
    guard let tile = Int(value), tile > 0 else { fail("invalid Dock size: \(value)") }
    return tile
}

var args = Array(CommandLine.arguments.dropFirst())
while !args.isEmpty {
    let flag = args.removeFirst()
    if flag == "-h" || flag == "--help" {
        print(usage)
        exit(0)
    }
    guard !args.isEmpty else { fail("missing value for \(flag)") }
    let value = args.removeFirst()
    switch flag {
    case "--terminal":
        guard let known = terminals[value] else {
            fail("unknown terminal: \(value) (supported: \(terminals.keys.sorted().joined(separator: ", ")))")
        }
        terminal = known
    case "--line-height":
        guard let multiplier = Double(value), multiplier > 0 else { fail("invalid line height: \(value)") }
        lineHeightOption = multiplier
    case "--family": family = value
    case "--style": style = value
    case "--size":
        guard let pt = Double(value), pt > 0 else { fail("invalid size: \(value)") }
        size = pt
    case "--dock-min": minTile = dockSize(value)
    case "--dock-max": maxTile = dockSize(value)
    case "--dock-prefer": preferTile = dockSize(value)
    case "--title-bar":
        guard let pt = Double(value), pt >= 0 else { fail("invalid title bar height: \(value)") }
        titleBarOption = pt
    default: fail("unknown option: \(flag)\n\(usage)")
    }
}
guard minTile <= maxTile else { fail("--dock-min \(minTile) is larger than --dock-max \(maxTile)") }
guard terminal.hasLineHeight || lineHeightOption == nil else {
    fail("--line-height does not apply to \(terminal.name)")
}
let lineHeight = lineHeightOption ?? 1.0
let titleBarHeight = titleBarOption ?? terminal.titleBarHeight

// Defaults from chezmoi data
// ----------------

func chezmoiFont() -> [String: Any] {
    let template = """
        {{ mergeOverwrite (deepCopy .fonts.config.terminal) \
        (dig "overrides" "\(terminal.overridesKey)" dict .fonts.config.terminal) | toJson }}
        """
    let process = Process()
    let stdout = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = ["chezmoi", "execute-template", template]
    process.standardOutput = stdout
    do { try process.run() } catch { fail("unable to run chezmoi: \(error.localizedDescription)") }
    let data = stdout.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    guard process.terminationStatus == 0,
        let font = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { fail("unable to read font config from chezmoi; pass --family, --style, and --size") }
    return font
}

if family == nil || style == nil || size == nil {
    let font = chezmoiFont()
    family = family ?? font["family"] as? String
    style = style ?? (font["styles"] as? [String: Any])?["normal"] as? String
    size = size ?? (font["size"] as? NSNumber)?.doubleValue
}
guard let family, let style, let size else { fail("incomplete font config in chezmoi data") }

// Cell height
// ----------------

func cellHeight(points: Double, scale: Double) -> Int {
    let attributes =
        [kCTFontFamilyNameAttribute: family, kCTFontStyleNameAttribute: style] as CFDictionary
    let font = CTFontCreateWithFontDescriptor(
        CTFontDescriptorCreateWithAttributes(attributes), points * scale, nil)
    // CoreText silently substitutes another font when there is no match.
    guard CTFontCopyFamilyName(font) as String == family,
        CTFontCopyName(font, kCTFontStyleNameKey) as String? == style
    else { fail("font not found: \(family) \(style)") }
    return terminal.cellHeight(font, lineHeight)
}

// Screen and Dock
// ----------------

guard let screen = NSScreen.main else { fail("no screen found") }
let scale = Double(screen.backingScaleFactor)
let dockHeight = Double(screen.visibleFrame.minY - screen.frame.minY)
let menuBarHeight = Double(screen.frame.maxY - screen.visibleFrame.maxY)

guard dockHeight > 0 else {
    fail("Dock is hidden or not at the bottom; its size does not affect the window height")
}
guard let tileSize = UserDefaults(suiteName: "com.apple.dock")?.object(forKey: "tilesize") as? NSNumber
else { fail("unable to read the current Dock size") }
let currentTile = Int(tileSize.doubleValue.rounded())
let dockOverhead = dockHeight - Double(currentTile)
let preferredTile = preferTile ?? currentTile

/// Rows and leftover pixels for a window filling the screen above the Dock.
func fit(tile: Int, cell: Int) -> (rows: Int, leftover: Int) {
    let points = Double(screen.frame.height) - menuBarHeight - titleBarHeight - dockOverhead - Double(tile)
    let pixels = Int((points * scale).rounded())
    return (pixels / cell, pixels % cell)
}

/// Aligned Dock sizes (no leftover pixels) within the limits, closest to the
/// preferred size first. Ties go to the smaller size.
func alignedTiles(cell: Int) -> [Int] {
    (minTile...maxTile)
        .filter { fit(tile: $0, cell: cell).leftover == 0 }
        .sorted { (abs($0 - preferredTile), $0) < (abs($1 - preferredTile), $1) }
}

// Report
// ----------------

func format(_ points: Double) -> String {
    points == points.rounded() ? String(Int(points)) : String(points)
}

// Resolve the font first, so a bad family or style fails before any output.
let cell = cellHeight(points: size, scale: scale)

let supported = terminals.values.map(\.name).sorted().joined(separator: ", ")
print("Terminal: \(terminal.name) (supported: \(supported); others may not align)")
print("Font:     \(family) \(style)" + (terminal.hasLineHeight ? ", line height \(lineHeight)" : ""))
print("Screen:   \(Int(screen.frame.width))x\(Int(screen.frame.height)) pt @\(format(scale))x")
print("Bars:     menu \(format(menuBarHeight)) pt, title \(format(titleBarHeight)) pt")
print("Dock:     size \(currentTile) (\(format(dockHeight)) pt tall)")
print("")
print("  Size  Cell   Rows  Leftover  Aligned Dock sizes (\(minTile)-\(maxTile), closest to \(preferredTile) first)")

let sizes = stride(from: size - 1, through: size + 1, by: 0.5).filter { $0 > 0 }
for points in sizes {
    let cell = cellHeight(points: points, scale: scale)
    let (rows, leftover) = fit(tile: currentTile, cell: cell)
    let tiles = alignedTiles(cell: cell)
    let columns = [
        (points == size ? "> " : "  ") + format(points).padding(toLength: 4, withPad: " ", startingAt: 0),
        "\(cell) px".padding(toLength: 5, withPad: " ", startingAt: 0),
        String(rows).padding(toLength: 4, withPad: " ", startingAt: 0),
        "\(leftover) px".padding(toLength: 8, withPad: " ", startingAt: 0),
        tiles.isEmpty ? "none" : tiles.map(String.init).joined(separator: ", "),
    ]
    print(columns.joined(separator: "  "))
}

print("")
if let tile = alignedTiles(cell: cell).first {
    if tile == currentTile {
        print("Dock size \(currentTile) is already the best fit for size \(format(size)).")
    } else {
        if fit(tile: currentTile, cell: cell).leftover == 0 {
            let reason =
                (minTile...maxTile).contains(currentTile)
                ? "not the closest to \(preferredTile)" : "outside \(minTile)-\(maxTile)"
            print("Dock size \(currentTile) is aligned, but \(reason).")
        }
        print("To align size \(format(size)), run:")
        print("")
        print("  defaults write com.apple.dock tilesize -int \(tile); killall Dock")
    }
} else {
    print("No Dock size within \(minTile)-\(maxTile) aligns size \(format(size)); try another font size.")
}
