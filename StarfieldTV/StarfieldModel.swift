import SwiftUI

enum ScreensaverMode: String, CaseIterable, Identifiable {
    case starfield = "Starfield"
    case warpDrive = "Warp Drive"
    case flyingApples = "Flying Apples"
    case mystify = "Mystify"

    var id: String { rawValue }

    func stepped(by delta: Int) -> ScreensaverMode {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        let offset = ((index + delta) % all.count + all.count) % all.count
        return all[offset]
    }
}

enum StarSpeed: String, CaseIterable, Identifiable {
    case slow = "0.5×"
    case normal = "1.0×"
    case fast = "1.5×"
    case hyper = "2.0×"

    var id: String { rawValue }
    var label: String { rawValue }

    var multiplier: Double {
        switch self {
        case .slow: 0.5
        case .normal: 1.0
        case .fast: 1.5
        case .hyper: 2.0
        }
    }

    func stepped(by delta: Int, wrap: Bool = false) -> StarSpeed {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 1
        if wrap {
            let offset = ((index + delta) % all.count + all.count) % all.count
            return all[offset]
        }
        let clamped = min(max(index + delta, 0), all.count - 1)
        return all[clamped]
    }
}

enum StarDensity: String, CaseIterable, Identifiable {
    case low = "Low"
    case normal = "Normal"
    case high = "High"

    var id: String { rawValue }

    var starCount: Int {
        switch self {
        case .low: 180
        case .normal: 360
        case .high: 540
        }
    }

    var mystifyPolygonCount: Int {
        switch self {
        case .low: 1
        case .normal: 2
        case .high: 3
        }
    }

    func stepped(by delta: Int) -> StarDensity {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 1
        let offset = ((index + delta) % all.count + all.count) % all.count
        return all[offset]
    }
}

enum ClockFormat: String, CaseIterable, Identifiable {
    case off = "Off"
    case twelveHour = "12-Hour"
    case twentyFourHour = "24-Hour"

    var id: String { rawValue }

    func stepped(by delta: Int) -> ClockFormat {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        let offset = ((index + delta) % all.count + all.count) % all.count
        return all[offset]
    }

    func formatted(date: Date) -> String {
        var calendar = Calendar.current
        calendar.locale = .current
        let hour24 = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let minuteText = minute < 10 ? "0\(minute)" : "\(minute)"

        switch self {
        case .off:
            return ""
        case .twelveHour:
            let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
            let period = hour24 < 12 ? "AM" : "PM"
            return "\(hour12):\(minuteText) \(period)"
        case .twentyFourHour:
            let hourText = hour24 < 10 ? "0\(hour24)" : "\(hour24)"
            return "\(hourText):\(minuteText)"
        }
    }

    /// Rotates anchor corner every 3 minutes and nudges pixel offset every minute to prevent OLED burn-in.
    static func oledSafePlacement(for date: Date) -> (alignment: Alignment, offset: CGSize) {
        let epochMinutes = max(0, Int(date.timeIntervalSince1970) / 60)
        let cornerSlot = (epochMinutes / 3) % 4
        let subShift = CGFloat((epochMinutes % 3) - 1) * 8

        switch cornerSlot {
        case 0:
            return (.bottomTrailing, CGSize(width: -8 + subShift, height: -4 + subShift))
        case 1:
            return (.bottomLeading, CGSize(width: 8 - subShift, height: -4 + subShift))
        case 2:
            return (.topTrailing, CGSize(width: -8 + subShift, height: 4 - subShift))
        default:
            return (.topLeading, CGSize(width: 8 - subShift, height: 4 - subShift))
        }
    }
}

enum AutoCycleInterval: String, CaseIterable, Identifiable {
    case off = "Off"
    case oneMinute = "1 min"
    case fiveMinutes = "5 min"
    case fifteenMinutes = "15 min"

    var id: String { rawValue }

    var seconds: Int? {
        switch self {
        case .off: nil
        case .oneMinute: 60
        case .fiveMinutes: 300
        case .fifteenMinutes: 900
        }
    }

    func stepped(by delta: Int) -> AutoCycleInterval {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        let offset = ((index + delta) % all.count + all.count) % all.count
        return all[offset]
    }
}

enum DisplayPalette: String, CaseIterable, Identifiable {
    case ega = "EGA Classic"
    case amber = "Amber CRT"
    case phosphor = "Green CRT"
    case mono = "Mono White"

    var id: String { rawValue }

    func stepped(by delta: Int) -> DisplayPalette {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        let offset = ((index + delta) % all.count + all.count) % all.count
        return all[offset]
    }

    var starHorizon: Color {
        switch self {
        case .ega, .mono: Color(white: 0.18)
        case .amber: Color(red: 0.22, green: 0.12, blue: 0.0)
        case .phosphor: Color(red: 0.03, green: 0.18, blue: 0.05)
        }
    }

    var starFar: Color {
        switch self {
        case .ega, .mono: Color(red: 1.0 / 3.0, green: 1.0 / 3.0, blue: 1.0 / 3.0)
        case .amber: Color(red: 0.46, green: 0.26, blue: 0.0)
        case .phosphor: Color(red: 0.06, green: 0.38, blue: 0.10)
        }
    }

    var starMid: Color {
        switch self {
        case .ega, .mono: Color(red: 2.0 / 3.0, green: 2.0 / 3.0, blue: 2.0 / 3.0)
        case .amber: Color(red: 0.78, green: 0.48, blue: 0.04)
        case .phosphor: Color(red: 0.14, green: 0.72, blue: 0.22)
        }
    }

    var starNear: Color {
        switch self {
        case .ega, .mono: .white
        case .amber: Color(red: 1.0, green: 0.74, blue: 0.18)
        case .phosphor: Color(red: 0.40, green: 1.0, blue: 0.45)
        }
    }

    var appleQuadrantsRGBA: [(UInt8, UInt8, UInt8)] {
        switch self {
        case .ega:
            [
                (255, 85, 85),     // EGA bright red
                (85, 255, 85),     // EGA bright green
                (85, 85, 255),     // EGA bright blue
                (255, 255, 85)     // EGA yellow
            ]
        case .amber:
            [
                (255, 194, 51),
                (224, 143, 15),
                (178, 102, 5),
                (245, 168, 30)
            ]
        case .phosphor:
            [
                (115, 255, 128),
                (56, 220, 76),
                (26, 163, 46),
                (87, 240, 102)
            ]
        case .mono:
            [
                (255, 255, 255),
                (204, 204, 204),
                (153, 153, 153),
                (230, 230, 230)
            ]
        }
    }

    var mystifyTrails: [(lead: Color, mid: Color, tail: Color)] {
        switch self {
        case .ega:
            [
                (
                    Color(red: 1.0 / 3.0, green: 1, blue: 1),
                    Color(red: 0, green: 2.0 / 3.0, blue: 2.0 / 3.0),
                    Color(red: 0, green: 0.30, blue: 0.38)
                ),
                (
                    Color(red: 1, green: 1.0 / 3.0, blue: 1),
                    Color(red: 2.0 / 3.0, green: 0, blue: 2.0 / 3.0),
                    Color(red: 0.36, green: 0, blue: 0.36)
                ),
                (
                    Color(red: 1, green: 1, blue: 1.0 / 3.0),
                    Color(red: 0.72, green: 0.60, blue: 0),
                    Color(red: 0.36, green: 0.28, blue: 0)
                )
            ]
        case .amber:
            [
                (
                    Color(red: 1.0, green: 0.76, blue: 0.20),
                    Color(red: 0.70, green: 0.44, blue: 0.04),
                    Color(red: 0.34, green: 0.19, blue: 0.0)
                ),
                (
                    Color(red: 0.90, green: 0.56, blue: 0.08),
                    Color(red: 0.56, green: 0.32, blue: 0.02),
                    Color(red: 0.26, green: 0.14, blue: 0.0)
                ),
                (
                    Color(red: 1.0, green: 0.86, blue: 0.42),
                    Color(red: 0.74, green: 0.50, blue: 0.08),
                    Color(red: 0.36, green: 0.22, blue: 0.02)
                )
            ]
        case .phosphor:
            [
                (
                    Color(red: 0.42, green: 1.0, blue: 0.46),
                    Color(red: 0.16, green: 0.66, blue: 0.22),
                    Color(red: 0.06, green: 0.30, blue: 0.09)
                ),
                (
                    Color(red: 0.22, green: 0.84, blue: 0.30),
                    Color(red: 0.10, green: 0.50, blue: 0.16),
                    Color(red: 0.04, green: 0.22, blue: 0.07)
                ),
                (
                    Color(red: 0.68, green: 1.0, blue: 0.70),
                    Color(red: 0.24, green: 0.72, blue: 0.28),
                    Color(red: 0.08, green: 0.34, blue: 0.11)
                )
            ]
        case .mono:
            [
                (.white, Color(white: 0.60), Color(white: 0.26)),
                (Color(white: 0.82), Color(white: 0.46), Color(white: 0.20)),
                (Color(white: 0.92), Color(white: 0.54), Color(white: 0.24))
            ]
        }
    }

    var titleBarBackground: Color {
        switch self {
        case .ega: Color(red: 0, green: 0, blue: 2.0 / 3.0)
        case .amber: Color(red: 0.40, green: 0.23, blue: 0.0)
        case .phosphor: Color(red: 0.05, green: 0.28, blue: 0.08)
        case .mono: Color(white: 0.18)
        }
    }

    var titleBarText: Color {
        switch self {
        case .ega, .mono: .white
        case .amber: Color(red: 1.0, green: 0.86, blue: 0.45)
        case .phosphor: Color(red: 0.72, green: 1.0, blue: 0.74)
        }
    }

    var borderOuter: Color {
        switch self {
        case .ega: Color(red: 1.0 / 3.0, green: 1, blue: 1)
        case .amber: Color(red: 1.0, green: 0.70, blue: 0.12)
        case .phosphor: Color(red: 0.28, green: 0.95, blue: 0.36)
        case .mono: Color(white: 0.88)
        }
    }

    var borderInner: Color {
        switch self {
        case .ega: Color(red: 0, green: 0, blue: 2.0 / 3.0)
        case .amber: Color(red: 0.50, green: 0.28, blue: 0.02)
        case .phosphor: Color(red: 0.08, green: 0.44, blue: 0.12)
        case .mono: Color(white: 0.34)
        }
    }

    var accent: Color {
        switch self {
        case .ega: Color(red: 1, green: 1, blue: 1.0 / 3.0)
        case .amber: Color(red: 1.0, green: 0.84, blue: 0.32)
        case .phosphor: Color(red: 0.68, green: 1.0, blue: 0.70)
        case .mono: .white
        }
    }

    var primaryText: Color {
        switch self {
        case .ega: Color(red: 1.0 / 3.0, green: 1, blue: 1)
        case .amber: Color(red: 1.0, green: 0.72, blue: 0.16)
        case .phosphor: Color(red: 0.32, green: 0.95, blue: 0.38)
        case .mono: Color(white: 0.90)
        }
    }

    var secondaryText: Color {
        switch self {
        case .ega: Color(red: 2.0 / 3.0, green: 2.0 / 3.0, blue: 2.0 / 3.0)
        case .amber: Color(red: 0.74, green: 0.46, blue: 0.06)
        case .phosphor: Color(red: 0.18, green: 0.66, blue: 0.22)
        case .mono: Color(white: 0.56)
        }
    }

    var focusBackground: Color {
        switch self {
        case .ega: Color(red: 0, green: 0, blue: 2.0 / 3.0)
        case .amber: Color(red: 0.94, green: 0.62, blue: 0.08)
        case .phosphor: Color(red: 0.24, green: 0.86, blue: 0.30)
        case .mono: .white
        }
    }

    var focusText: Color {
        switch self {
        case .ega: .white
        case .amber, .phosphor, .mono: .black
        }
    }

    var wordmarkPrimary: Color {
        switch self {
        case .ega: Color(red: 1.0 / 3.0, green: 1.0 / 3.0, blue: 1)
        case .amber: Color(red: 1.0, green: 0.72, blue: 0.16)
        case .phosphor: Color(red: 0.32, green: 0.96, blue: 0.38)
        case .mono: .white
        }
    }

    var wordmarkShadow: Color {
        switch self {
        case .ega: Color(red: 0, green: 0, blue: 2.0 / 3.0)
        case .amber: Color(red: 0.42, green: 0.22, blue: 0.0)
        case .phosphor: Color(red: 0.06, green: 0.36, blue: 0.08)
        case .mono: Color(white: 0.32)
        }
    }
}

struct Star: Equatable {
    let x: CGFloat
    let y: CGFloat
    let z0: Double
}

struct MystifyVertex: Equatable {
    let x0: Double
    let y0: Double
    let vx: Double
    let vy: Double
}

struct SettingsSnapshot: Equatable {
    var mode: ScreensaverMode = .starfield
    var speed: StarSpeed = .normal
    var density: StarDensity = .normal
    var palette: DisplayPalette = .ega
    var scanlines = false
    var clockFormat: ClockFormat = .off
    var autoCycle: AutoCycleInterval = .off
    var paused = false
}

final class StarfieldClock {
    private(set) var elapsed: Double = 0
    private(set) var activeSpeed: Double = 1.0
    private var initializedSpeed = false
    private var lastDate: Date?

    @discardableResult
    func advance(
        to date: Date,
        targetSpeed: Double,
        reduceMotion: Bool = false,
        paused: Bool
    ) -> (elapsed: Double, activeSpeed: Double) {
        let desired = reduceMotion ? min(targetSpeed, 0.35) : targetSpeed
        if !initializedSpeed {
            activeSpeed = desired
            initializedSpeed = true
        }
        defer { lastDate = paused ? nil : date }
        guard !paused, let lastDate else {
            return (elapsed, activeSpeed)
        }

        let dt = min(max(date.timeIntervalSince(lastDate), 0), 0.1)
        // Smooth thruster velocity ramp (~0.3s time constant) so speed steps never snap abruptly.
        activeSpeed += (desired - activeSpeed) * min(1.0, dt * 7.5)
        elapsed += dt * activeSpeed * 0.10
        return (elapsed, activeSpeed)
    }
}

enum StarSimulation {
    static let minimumRadialClearance: Double = 0.09

    static let stars: [Star] = {
        var state: UInt64 = 0x5EED_CAFE_1995
        func nextUnit() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 11) / Double(1 << 53)
        }

        return (0..<540).map { _ in
            var x = nextUnit() * 2 - 1
            var y = nextUnit() * 2 - 1
            let r = hypot(x, y)
            if r < minimumRadialClearance {
                let angle = nextUnit() * .pi * 2
                x = cos(angle) * 0.10
                y = sin(angle) * 0.10
            }
            return Star(x: x, y: y, z0: nextUnit())
        }
    }()

    static let applesLow: [Star] = stars.prefix(28).sorted { $0.z0 < $1.z0 }
    static let applesNormal: [Star] = stars.prefix(48).sorted { $0.z0 < $1.z0 }
    static let applesHigh: [Star] = stars.prefix(72).sorted { $0.z0 < $1.z0 }

    static let mystifyPolygons: [[MystifyVertex]] = {
        var state: UInt64 = 0x1992_3110_BEEF
        func nextUnit() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 11) / Double(1 << 53)
        }

        return (0..<3).map { _ in
            (0..<4).map { _ in
                let speedX = (0.95 + nextUnit() * 0.75) * (nextUnit() < 0.5 ? -1 : 1)
                let speedY = (0.95 + nextUnit() * 0.75) * (nextUnit() < 0.5 ? -1 : 1)
                return MystifyVertex(
                    x0: nextUnit() * 2.0,
                    y0: nextUnit() * 2.0,
                    vx: speedX,
                    vy: speedY
                )
            }
        }
    }()

    /// Binary search ($O(\log n)$) on `z0`-sorted stars for exact back-to-front painter's order.
    static func depthSplitIndex(in sortedStars: [Star], progress: Double) -> Int {
        let threshold = 1.0 - progress
        var low = 0
        var high = sortedStars.count
        while low < high {
            let mid = (low + high) / 2
            if sortedStars[mid].z0 < threshold {
                low = mid + 1
            } else {
                high = mid
            }
        }
        return low
    }

    /// Analytical triangle-wave reflection mapping any real `u` into `[0, 1]` with elastic wall bounces.
    static func triangleBounce(_ u: Double) -> CGFloat {
        let mod = ((u.truncatingRemainder(dividingBy: 2.0)) + 2.0).truncatingRemainder(dividingBy: 2.0)
        return CGFloat(mod <= 1.0 ? mod : 2.0 - mod)
    }

    /// Stepped 4-level CRT horizon fade-in over `z ∈ [0.88, 1.0]` so distant sprites materialize smoothly.
    static func horizonAlpha(forZ z: Double) -> CGFloat {
        if z <= 0.88 { return 1.0 }
        if z <= 0.92 { return 0.75 }
        if z <= 0.96 { return 0.50 }
        return 0.25
    }
}
