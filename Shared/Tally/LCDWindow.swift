//
//  LCDWindow.swift
//  SimplerLogger
//

import SwiftUI

/// A time shown like an old digital watch: dark seven-segment digits, slanted a little, on a pale grey-green LCD
/// in a plastic bezel. Timers use it and counts keep the tally drums (`CountWindow`), so the look itself says
/// whether a number is a count or a time. Purely visual, so it's hidden from VoiceOver; the same time is always
/// in the text next to it.
struct LCDWindow: View {
    enum Size {
        /// List rows: hours and minutes ("0:42"), in exactly the footprint of a small `CountWindow`, so names
        /// line up whichever window a row has.
        case small
        /// The counter screen: hours, minutes and seconds ("0:42:00").
        case large
    }

    let duration: TimeInterval
    var size: Size = .small
    /// Off for the dim half of a running stopwatch's blink (`LCDStopwatch`).
    var colonLit = true
    @ScaledMetric(relativeTo: .body) private var dynamicScale: CGFloat = 1
    @Environment(\.colorScheme) private var colorScheme

    /// Grows with Dynamic Type up to 1.5x, like the cap, so the large window ("0:00:00") still fits an SE's
    /// width at the biggest sizes. The list hides the small one at accessibility sizes, so its cap never shows.
    private var scale: CGFloat { min(dynamicScale, 1.5) }

    /// "0:42": hours and minutes.
    static func hoursMinutesText(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        return String(format: "%d:%02d", seconds / 3600, seconds / 60 % 60)
    }

    /// "0:12:48": hours, minutes and seconds.
    static func timerText(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        return String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }

    private static let ink = Color(rgb: 0x1B2016)
    private static let bezel = LinearGradient(
        colors: [Color(rgb: 0x4A4D52), Color(rgb: 0x232528)], startPoint: .top, endPoint: .bottom
    )

    /// Dimmer in dark mode, like the cap, so it doesn't glare.
    private var panel: LinearGradient {
        let colors: [UInt32] = colorScheme == .dark ? [0x959E86, 0x858E76] : [0xBCC5AB, 0xA9B397]
        return LinearGradient(colors: colors.map { Color(rgb: $0) }, startPoint: .top, endPoint: .bottom)
    }

    private var digitSize: CGSize {
        switch size {
        case .small: CGSize(width: 12 * scale, height: 20 * scale)
        case .large: CGSize(width: 22 * scale, height: 38 * scale)
        }
    }

    var body: some View {
        let digit = digitSize
        let corner: CGFloat = size == .small ? 3 : 5
        let text = size == .small ? Self.hoursMinutesText(duration) : Self.timerText(duration)
        HStack(spacing: digit.width * 0.26) {
            ForEach(Array(text.enumerated()), id: \.offset) { _, character in
                if character == ":" {
                    LCDColon()
                        .fill(Self.ink.opacity(colonLit ? 0.92 : 0.07))
                        .frame(width: digit.width * 0.28, height: digit.height)
                } else {
                    // Every segment shows faintly, as on a real LCD; the lit ones are drawn over them.
                    ZStack {
                        SevenSegmentDigit(segments: SevenSegmentDigit.all).fill(Self.ink.opacity(0.07))
                        SevenSegmentDigit(character: character).fill(Self.ink.opacity(0.92))
                    }
                    .frame(width: digit.width, height: digit.height)
                }
            }
        }
        // The small panel plus its bezel is 72 x 34, the same as a small `CountWindow`.
        .frame(width: size == .small ? 66 * scale : nil, height: size == .small ? 28 * scale : nil)
        .padding(size == .small ? 0 : 10 * scale)
        .background(panel, in: .rect(cornerRadius: corner))
        .overlay(RoundedRectangle(cornerRadius: corner).strokeBorder(.black.opacity(0.45), lineWidth: 1))
        .padding(size == .small ? 3 : 6)
        .background(Self.bezel, in: .rect(cornerRadius: corner + 3))
        .overlay(RoundedRectangle(cornerRadius: corner + 3).strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
        .accessibilityHidden(true)
    }
}

/// A running timer's `LCDWindow`: the time since `start`, with the colons blinking each half second like a
/// stopwatch. They stay lit with Reduce Motion on.
struct LCDStopwatch: View {
    let start: Date
    var size: LCDWindow.Size = .small
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: start, by: 0.5)) { context in
            let elapsed = context.date.timeIntervalSince(start)
            LCDWindow(duration: elapsed, size: size, colonLit: reduceMotion || Int(elapsed * 2) % 2 == 0)
        }
    }
}

/// One seven-segment digit, slanted forward like a watch's LCD. Bits 0–6 of `segments` are the usual
/// segments a–g: top, top right, bottom right, bottom, bottom left, top left, middle.
struct SevenSegmentDigit: Shape {
    let segments: UInt8
    static let all: UInt8 = 0x7F

    init(segments: UInt8) {
        self.segments = segments
    }

    /// The digit `character`; anything else lights nothing.
    init(character: Character) {
        let digits: [UInt8] = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F]
        segments = character.wholeNumberValue.flatMap { digits.indices.contains($0) ? digits[$0] : nil } ?? 0
    }

    func path(in rect: CGRect) -> Path {
        let width = rect.width, height = rect.height
        let thickness = width * 0.2, gap = thickness * 0.14, slant = 0.08
        let half = thickness / 2
        /// A point in the digit's box, sheared so the top leans right.
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x + slant * (height / 2 - y), y: rect.minY + y)
        }
        /// A horizontal segment centred on `y`, pointed at both ends.
        func horizontal(_ y: CGFloat) -> [CGPoint] {
            let a = half + gap, b = width - half - gap
            return [point(a, y), point(a + half, y - half), point(b - half, y - half),
                    point(b, y), point(b - half, y + half), point(a + half, y + half)]
        }
        /// A vertical segment centred on `x`, from `top` to `bottom`, pointed at both ends.
        func vertical(_ x: CGFloat, _ top: CGFloat, _ bottom: CGFloat) -> [CGPoint] {
            let a = top + gap, b = bottom - gap
            return [point(x, a), point(x + half, a + half), point(x + half, b - half),
                    point(x, b), point(x - half, b - half), point(x - half, a + half)]
        }
        let left = half, right = width - half, top = half, middle = height / 2, bottom = height - half
        let shapes = [
            horizontal(top), vertical(right, top, middle), vertical(right, middle, bottom), horizontal(bottom),
            vertical(left, middle, bottom), vertical(left, top, middle), horizontal(middle),
        ]
        var path = Path()
        for (index, shape) in shapes.enumerated() where segments & (1 << index) != 0 {
            path.addLines(shape)
            path.closeSubpath()
        }
        return path
    }
}

/// The colon between an LCD's digits: two small squares.
struct LCDColon: Shape {
    func path(in rect: CGRect) -> Path {
        let side = rect.width * 0.8
        var path = Path()
        for y in [rect.height * 0.32, rect.height * 0.68] {
            path.addRect(CGRect(x: rect.midX - side / 2, y: rect.minY + y - side / 2, width: side, height: side))
        }
        return path
    }
}
