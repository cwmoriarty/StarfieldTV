import SwiftUI

enum ScreensaverPack: String, CaseIterable, Identifiable {
    case featured = "Featured (32)"
    case all = "All (176)"
    case core = "Core (5)"
    case win95GL = "Win95 3D (5)"
    case classics = "90s Pack (50)"
    case plus98 = "MS Plus! & 98 (25)"
    case macOSPPC = "Mac OS X (19)"
    case afterDark = "After Dark (17)"
    case workstation = "X11 / SGI (21)"
    case retro8Bit = "8/16-Bit (28)"
    case demoscene = "Demoscene (6)"

    static let featuredModes: [ScreensaverMode] = [
        .pipes3D, .maze3D, .flowerBox3D, .flyingObjects3D, .text3D,
        .fishTank, .adToasters, .sierraCastaway, .osxFlurry,
        .sgiGears, .sgiAtlantis, .beosTeapot, .sgiHypercube, .sgiElectroPaint,
        .x11Sproingies, .x11GLPlanet, .x11Rubik, .x11Moebius, .x11Superquadrics,
        .nextSwirl, .nextPolyhedra,
        .starfield, .warpDrive, .mystify, .fireworks, .citySkyline, .raindropsGlass,
        .plus95Space, .plus95Nature, .osxBeach, .osxForest, .demoElevated
    ]

    var id: String { rawValue }

    var modes: [ScreensaverMode] {
        switch self {
        case .featured: Self.featuredModes
        case .all: ScreensaverMode.allCases
        default: ScreensaverMode.allCases.filter { $0.pack == self }
        }
    }

    func stepped(by delta: Int) -> ScreensaverPack {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        let offset = ((index + delta) % all.count + all.count) % all.count
        return all[offset]
    }
}

enum ScreensaverMode: String, CaseIterable, Identifiable {
    // Core (5)
    case starfield = "Starfield"
    case warpDrive = "Warp Drive"
    case flyingApples = "Flying Apples"
    case mystify = "Mystify"
    case win95FlyingWindows = "Flying Windows"

    // Windows 95 OpenGL 3D (5)
    case pipes3D = "3D Pipes"
    case maze3D = "3D Maze"
    case flowerBox3D = "3D FlowerBox"
    case flyingObjects3D = "3D Flying Objects"
    case text3D = "3D Text"

    // 1991–1998 Classics Group A (25)
    case bezier = "Bézier"
    case marquee = "Marquee"
    case fishTank = "Fish Tank"
    case moire = "Moiré"
    case kaleidoscope = "Kaleidoscope"
    case gameOfLife = "Game of Life"
    case plasma = "Plasma"
    case fireworks = "Fireworks"
    case tunnel3D = "3D Tunnel"
    case lissajous = "Lissajous"
    case fire = "Fire"
    case rain = "Rain"
    case snowfall = "Snowfall"
    case lightning = "Lightning"
    case spirograph = "Spirograph"
    case radar = "Radar"
    case bouncingClock = "Bouncing Clock"
    case rasterBars = "Raster Bars"
    case ribbons = "Ribbons"
    case spiral = "Spiral"
    case swirl = "Swirl"
    case waves = "Waves"
    case checkerboard = "Checkerboard"
    case gridFlight = "Grid Flight"
    case starburst = "Starburst"

    // 1991–1998 Classics Group B (25)
    case metaballs = "Metaballs"
    case julia = "Julia"
    case mandelbrot = "Mandelbrot"
    case sierpinski = "Sierpinski"
    case dragonCurve = "Dragon Curve"
    case fractalTree = "Fractal Tree"
    case kochSnowflake = "Koch Snowflake"
    case hopalong = "Hopalong"
    case lorenz = "Lorenz"
    case rossler = "Rössler"
    case harmonograph = "Harmonograph"
    case pendulumWave = "Pendulum Wave"
    case orbits = "Orbits"
    case helix = "Helix"
    case cubeField = "Cube Field"
    case citySkyline = "City Skyline"
    case raindropsGlass = "Window Rain"
    case bounceBall = "Bounce Ball"
    case breakout = "Breakout"
    case pong = "Pong"
    case snake = "Snake"
    case langtonsAnt = "Langton's Ant"
    case circuit = "Circuit"
    case sonar = "Sonar"
    case tvStatic = "TV Static"

    // Microsoft Plus! 95 & Windows 98 (25)
    case plus95Golden = "Plus! 95: Golden Era"
    case plus95DaVinci = "Plus! 95: Da Vinci"
    case plus95Science = "Plus! 95: Science"
    case plus95Mystery = "Plus! 95: Mystery"
    case plus95Nature = "Plus! 95: Nature"
    case plus95InsidePC = "Plus! 95: Inside PC"
    case plus95Space = "Plus! 95: Space"
    case plus95Underwater = "Plus! 95: Underwater"
    case plus95Danger = "Plus! 95: Dangerous"
    case plus95Sixties = "Plus! 95: 60's USA"
    case plus95Jungle = "Plus! 95: Jungle"
    case plus95Travel = "Plus! 95: Travel"
    case plus95Sports = "Plus! 95: Sports"
    case win98Flag = "Win98: Flying Flag"
    case win98Channels = "Win98: Channel Screen Saver"
    case win98Leaves = "Plus! 98: Leaves"
    case win98Geometry = "Plus! 98: Geometry"
    case win98Organic = "Plus! 98: Organic Art"
    case win98SciFi = "Plus! 98: Sci-Fi"
    case plus98Architecture = "Plus! 98: Architecture"
    case plus98Baseball = "Plus! 98: Baseball"
    case plus98Cityscape = "Plus! 98: Cityscape"
    case plus98Jazz = "Plus! 98: Jazz"
    case plus98RockNRoll = "Plus! 98: Rock 'n' Roll"
    case plus98WorldTraveler = "Plus! 98: World Traveler"

    // Mac OS X PowerPC G3/G4/G5 (19)
    case osxFlurry = "OS X: Flurry"
    case osxSpectrum = "OS X: Spectrum"
    case osxArabesque = "OS X: Arabesque"
    case osxShell = "OS X: Shell"
    case osxRSS = "OS X: RSS Visualizer"
    case osxComputerName = "OS X: Computer Name"
    case osxWordOfTheDay = "OS X: Word of the Day"
    case osxITunes = "OS X: iTunes Artwork"
    case osxAbstract = "OS X: Abstract"
    case osxCosmos = "OS X: Cosmos"
    case osxBeach = "OS X: Beach"
    case osxForest = "OS X: Forest"
    case osxNaturePatterns = "OS X: Nature Patterns"
    case osxPaperShadow = "OS X: Paper Shadow"
    case osxFloatingApple = "OS X: Aqua Apple"
    case osxMosaic = "OS X: Mosaic (10.4)"
    case osxShiftingTiles = "OS X: Shifting Tiles (10.5)"
    case osxMessage = "OS X: Floating Message (10.5)"
    case osxReflections = "OS X: Reflections (10.5)"

    // After Dark & Classic Mac (17)
    case adToasters = "Flying Toasters"
    case sierraCastaway = "Johnny Castaway"
    case adDaredevil = "Daredevil Dan"
    case adHardRain = "Hard Rain"
    case adStarryNight = "Starry Night"
    case adMowingMan = "Mowing Man"
    case adSpotlight = "Spotlight"
    case adStringArt = "String Art"
    case adLunatic = "Lunatic Fringe"
    case adBadDog = "Bad Dog"
    case adAquarium = "Tropical Reef"
    case adGlobe = "Globe"
    case adWorms = "Can of Worms"
    case adSatori = "Satori"
    case adNocturnes = "Nocturnes"
    case adHallOfMirrors = "Hall of Mirrors"
    case adRay = "Ray (Chrome Spheres)"

    // X11 / XScreenSaver / SGI / NeXT / BeOS (21)
    case x11Boids = "Flocking Boids"
    case x11Substrate = "Substrate"
    case x11Truchet = "Truchet Tiles"
    case x11Penrose = "Penrose Aperiodic"
    case x11Pyro = "Pyro"
    case x11Rorschach = "Rorschach"
    case x11Coral = "Coral Growth"
    case x11GLMatrix = "GLMatrix"
    case x11Voronoi = "Voronoi Cells"
    case sgiGears = "Gears (glxgears)"
    case sgiAtlantis = "Atlantis"
    case sgiHypercube = "4D Hypercube"
    case sgiElectroPaint = "ElectroPaint (SGI)"
    case nextSwirl = "BackSpace Cube"
    case nextPolyhedra = "Polyhedra"
    case beosTeapot = "Utah Teapot 3D"
    case x11Sproingies = "Sproingies"
    case x11GLPlanet = "GLPlanet"
    case x11Rubik = "Rubik's Cube"
    case x11Moebius = "Moebius"
    case x11Superquadrics = "Superquadrics"

    // 8/16-Bit Vintage Computers (28)
    case c64TenPrint = "C64: 10 PRINT Maze"
    case c64Basic = "C64: READY Cursor"
    case c64Rasters = "C64: VIC-II Rasters"
    case c64Dycp = "C64: DYCP Scroller"
    case c64Sprites = "C64: Sprite Mux"
    case amigaGuru = "Amiga: Guru Meditation"
    case amigaVectorBalls = "Amiga: Vector Balls"
    case amigaGlenz = "Amiga: Glenz Vectors"
    case amigaTwister = "Amiga: Twister Bar"
    case amigaBobs = "Amiga: Unlimited Bobs"
    case stTunnel = "Atari ST: Star Tunnel"
    case stPalette = "Atari ST: Palette Cycle"
    case stCubes = "Atari ST: Wire Cubes"
    case stWave = "Atari ST: Blitter Wave"
    case zxTapeLoader = "ZX: Tape Loader"
    case zxAttrClash = "ZX: Attribute Clash"
    case zxElite = "ZX: Wireframe Ship"
    case bbcTeletext = "BBC: Mode 7 Teletext"
    case acornSolid = "Acorn: Solid 3D"
    case acornMandel = "Acorn: RISC Plasma"
    case x68kCybergrid = "X68k: Neon Grid"
    case x68kStarlanes = "X68k: Star Lanes"
    case pc98Sunset = "PC-98: Dither Sunset"
    case pc98Kanji = "PC-98: Terminal Rain"
    case msxSprites = "MSX: VDP Waves"
    case msxCity = "MSX: Night Flight"
    case a2Hgr = "Apple II: HGR Spiro"
    case a2Lores = "Apple II: Lo-Res Quilt"

    // Demoscene Productions (6)
    case demoSecondReality = "Second Reality (1993)"
    case demoStateOfTheArt = "State of the Art (1992)"
    case demoElevated = "Elevated 4K (2009)"
    case demoFr08 = ".the .product (2000)"
    case demoCopperMaster = "Copper Master (Amiga)"
    case demoRotozoom = "Rotozoom & Scroller"

    var id: String { rawValue }

    var pack: ScreensaverPack {
        switch self {
        case .starfield, .warpDrive, .flyingApples, .mystify, .win95FlyingWindows:
            return .core
        case .pipes3D, .maze3D, .flowerBox3D, .flyingObjects3D, .text3D:
            return .win95GL
        case .plus95Golden, .plus95DaVinci, .plus95Science, .plus95Mystery, .plus95Nature,
             .plus95InsidePC, .plus95Space, .plus95Underwater, .plus95Danger, .plus95Sixties,
             .plus95Jungle, .plus95Travel, .plus95Sports, .win98Flag, .win98Channels,
             .win98Leaves, .win98Geometry, .win98Organic, .win98SciFi,
             .plus98Architecture, .plus98Baseball, .plus98Cityscape, .plus98Jazz,
             .plus98RockNRoll, .plus98WorldTraveler:
            return .plus98
        case .osxFlurry, .osxSpectrum, .osxArabesque, .osxShell, .osxRSS,
             .osxComputerName, .osxWordOfTheDay, .osxITunes, .osxAbstract, .osxCosmos,
             .osxBeach, .osxForest, .osxNaturePatterns, .osxPaperShadow, .osxFloatingApple,
             .osxMosaic, .osxShiftingTiles, .osxMessage, .osxReflections:
            return .macOSPPC
        case .adToasters, .sierraCastaway, .adDaredevil, .adHardRain, .adStarryNight,
             .adMowingMan, .adSpotlight, .adStringArt, .adLunatic, .adBadDog, .adAquarium,
             .adGlobe, .adWorms, .adSatori, .adNocturnes, .adHallOfMirrors, .adRay:
            return .afterDark
        case .x11Boids, .x11Substrate, .x11Truchet, .x11Penrose, .x11Pyro,
             .x11Rorschach, .x11Coral, .x11GLMatrix, .x11Voronoi, .sgiGears,
             .sgiAtlantis, .sgiHypercube, .sgiElectroPaint, .nextSwirl, .nextPolyhedra,
             .beosTeapot, .x11Sproingies, .x11GLPlanet, .x11Rubik, .x11Moebius,
             .x11Superquadrics:
            return .workstation
        case .c64TenPrint, .c64Basic, .c64Rasters, .c64Dycp, .c64Sprites,
             .amigaGuru, .amigaVectorBalls, .amigaGlenz, .amigaTwister, .amigaBobs,
             .stTunnel, .stPalette, .stCubes, .stWave, .zxTapeLoader,
             .zxAttrClash, .zxElite, .bbcTeletext, .acornSolid, .acornMandel,
             .x68kCybergrid, .x68kStarlanes, .pc98Sunset, .pc98Kanji, .msxSprites,
             .msxCity, .a2Hgr, .a2Lores:
            return .retro8Bit
        case .demoSecondReality, .demoStateOfTheArt, .demoElevated, .demoFr08,
             .demoCopperMaster, .demoRotozoom:
            return .demoscene
        default:
            return .classics
        }
    }

    func stepped(by delta: Int, in pack: ScreensaverPack = .all) -> ScreensaverMode {
        let pool = pack.modes
        guard !pool.isEmpty else { return self }
        if let index = pool.firstIndex(of: self) {
            let offset = ((index + delta) % pool.count + pool.count) % pool.count
            return pool[offset]
        }
        return pool[0]
    }
}

enum RenderMode: String, CaseIterable, Identifiable {
    case hiDef = "Hi-Def"
    case original = "Original"

    var id: String { rawValue }

    func stepped(by delta: Int) -> RenderMode {
        self == .hiDef ? .original : .hiDef
    }
}

enum DisplayAspect: String, CaseIterable, Identifiable {
    case fill = "Fill"
    case crt4x3 = "4:3 CRT"

    var id: String { rawValue }

    func stepped(by delta: Int) -> DisplayAspect {
        self == .fill ? .crt4x3 : .fill
    }
}

enum MazeThemeOption: String, CaseIterable, Identifiable {
    case auto = "Auto"
    case brick = "Red Brick"
    case marble = "Marble"
    case psych = "Psychedelic"
    case stone = "Stone"

    var id: String { rawValue }

    var fixedIndex: Int? {
        switch self {
        case .auto: nil
        case .brick: 0
        case .marble: 1
        case .psych: 2
        case .stone: 3
        }
    }

    func stepped(by delta: Int) -> MazeThemeOption {
        let all = Self.allCases
        let idx = all.firstIndex(of: self) ?? 0
        return all[((idx + delta) % all.count + all.count) % all.count]
    }
}

enum PipeJointOption: String, CaseIterable, Identifiable {
    case mixed = "Mixed"
    case ball = "Ball"
    case elbow = "Elbow"

    var id: String { rawValue }

    func stepped(by delta: Int) -> PipeJointOption {
        let all = Self.allCases
        let idx = all.firstIndex(of: self) ?? 0
        return all[((idx + delta) % all.count + all.count) % all.count]
    }
}

enum PipeSurfaceOption: String, CaseIterable, Identifiable {
    case auto = "Auto"
    case solid = "Solid"
    case candy = "Candy Cane"

    var id: String { rawValue }

    func stepped(by delta: Int) -> PipeSurfaceOption {
        let all = Self.allCases
        let idx = all.firstIndex(of: self) ?? 0
        return all[((idx + delta) % all.count + all.count) % all.count]
    }
}

enum ToastDarknessOption: String, CaseIterable, Identifiable {
    case light = "Light"
    case medium = "Medium"
    case dark = "Dark"
    case burnt = "Burnt"

    var id: String { rawValue }

    var darknessValue: Double {
        switch self {
        case .light: 0.25
        case .medium: 0.52
        case .dark: 0.74
        case .burnt: 0.94
        }
    }

    func stepped(by delta: Int) -> ToastDarknessOption {
        let all = Self.allCases
        let idx = all.firstIndex(of: self) ?? 1
        return all[((idx + delta) % all.count + all.count) % all.count]
    }
}

enum TextSpinOption: String, CaseIterable, Identifiable {
    case auto = "Auto"
    case seesaw = "See-Saw"
    case spin = "Spin"
    case wobble = "Wobble"
    case tumble = "Tumble"

    var id: String { rawValue }

    var fixedStyle: Int? {
        switch self {
        case .auto: nil
        case .seesaw: 0
        case .spin: 1
        case .wobble: 2
        case .tumble: 3
        }
    }

    func stepped(by delta: Int) -> TextSpinOption {
        let all = Self.allCases
        let idx = all.firstIndex(of: self) ?? 0
        return all[((idx + delta) % all.count + all.count) % all.count]
    }
}

enum TextSurfaceOption: String, CaseIterable, Identifiable {
    case chrome = "Chrome"
    case solid = "Solid"

    var id: String { rawValue }

    func stepped(by delta: Int) -> TextSurfaceOption {
        self == .chrome ? .solid : .chrome
    }
}

enum FlurryPresetOption: String, CaseIterable, Identifiable {
    case classic = "Classic"
    case fire = "Fire"
    case water = "Water"
    case psychedelic = "Psychedelic"
    case rgb = "RGB"

    var id: String { rawValue }

    func stepped(by delta: Int) -> FlurryPresetOption {
        let all = Self.allCases
        let idx = all.firstIndex(of: self) ?? 0
        return all[((idx + delta) % all.count + all.count) % all.count]
    }
}

struct SaverOptions: Equatable {
    var mazeTheme: MazeThemeOption = .auto
    var mazeOverlay: Bool = false
    var pipeJoint: PipeJointOption = .mixed
    var pipeSurface: PipeSurfaceOption = .auto
    var toastDarkness: ToastDarknessOption = .medium
    var textSpin: TextSpinOption = .auto
    var textSurface: TextSurfaceOption = .chrome
    var flurryPreset: FlurryPresetOption = .classic
}

enum RetroFilterMode: String, CaseIterable, Identifiable {
    case off = "Off"
    case crtTrinitron = "CRT Trinitron"
    case crtShadowMask = "VGA Shadow Mask"
    case sharpBilinear = "Sharp Bilinear"
    case scale2x = "Scale2x"

    var id: String { rawValue }

    var shaderCode: Float {
        switch self {
        case .off: 0
        case .crtTrinitron: 1
        case .crtShadowMask: 2
        case .sharpBilinear: 3
        case .scale2x: 4
        }
    }

    func stepped(by delta: Int) -> RetroFilterMode {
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

    var scaleFactor: Double {
        switch self {
        case .low: 0.65
        case .normal: 1.0
        case .high: 1.35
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

enum AmbientSoundMode: String, CaseIterable, Identifiable {
    case off = "Off"
    case ambient = "Ambient"

    var id: String { rawValue }

    func stepped(by delta: Int) -> AmbientSoundMode {
        self == .off ? .ambient : .off
    }
}

enum SleepTimerOption: String, CaseIterable, Identifiable {
    case off = "Off"
    case fifteenMinutes = "15 min"
    case thirtyMinutes = "30 min"
    case sixtyMinutes = "60 min"

    var id: String { rawValue }

    var seconds: Int? {
        switch self {
        case .off: nil
        case .fifteenMinutes: 900
        case .thirtyMinutes: 1800
        case .sixtyMinutes: 3600
        }
    }

    func stepped(by delta: Int) -> SleepTimerOption {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        let offset = ((index + delta) % all.count + all.count) % all.count
        return all[offset]
    }
}

struct PaletteRGB: Equatable {
    let r: Double
    let g: Double
    let b: Double

    func scaled(by k: Double) -> Color {
        let f = max(0.0, min(1.0, k))
        return Color(red: min(1, r * f), green: min(1, g * f), blue: min(1, b * f))
    }

    func color(alpha: Double = 1.0) -> Color {
        Color(red: min(1, max(0, r)), green: min(1, max(0, g)), blue: min(1, max(0, b)), opacity: alpha)
    }

    func mixed(with other: PaletteRGB, t: Double) -> PaletteRGB {
        let f = max(0.0, min(1.0, t))
        return PaletteRGB(
            r: r + (other.r - r) * f,
            g: g + (other.g - g) * f,
            b: b + (other.b - b) * f
        )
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

    /// 6-slot base colors for 3D OpenGL objects, plasma, fireworks, and multi-hue retro modes.
    var rgbAccents: [PaletteRGB] {
        switch self {
        case .ega:
            [
                PaletteRGB(r: 0.25, g: 0.92, b: 0.96), // Cyan
                PaletteRGB(r: 0.96, g: 0.32, b: 0.30), // Red
                PaletteRGB(r: 0.30, g: 0.94, b: 0.40), // Green
                PaletteRGB(r: 0.98, g: 0.90, b: 0.28), // Yellow
                PaletteRGB(r: 0.95, g: 0.36, b: 0.95), // Magenta
                PaletteRGB(r: 0.42, g: 0.62, b: 1.00)  // Sky blue
            ]
        case .amber:
            [
                PaletteRGB(r: 1.00, g: 0.78, b: 0.22),
                PaletteRGB(r: 0.88, g: 0.54, b: 0.06),
                PaletteRGB(r: 1.00, g: 0.88, b: 0.46),
                PaletteRGB(r: 0.74, g: 0.42, b: 0.04),
                PaletteRGB(r: 0.96, g: 0.66, b: 0.14),
                PaletteRGB(r: 0.58, g: 0.32, b: 0.02)
            ]
        case .phosphor:
            [
                PaletteRGB(r: 0.40, g: 1.00, b: 0.45),
                PaletteRGB(r: 0.18, g: 0.78, b: 0.26),
                PaletteRGB(r: 0.70, g: 1.00, b: 0.72),
                PaletteRGB(r: 0.10, g: 0.58, b: 0.18),
                PaletteRGB(r: 0.28, g: 0.90, b: 0.36),
                PaletteRGB(r: 0.08, g: 0.42, b: 0.12)
            ]
        case .mono:
            [
                PaletteRGB(r: 1.00, g: 1.00, b: 1.00),
                PaletteRGB(r: 0.82, g: 0.82, b: 0.82),
                PaletteRGB(r: 0.68, g: 0.68, b: 0.68),
                PaletteRGB(r: 0.92, g: 0.92, b: 0.92),
                PaletteRGB(r: 0.54, g: 0.54, b: 0.54),
                PaletteRGB(r: 0.76, g: 0.76, b: 0.76)
            ]
        }
    }

    func shaded(index: Int, intensity: Double) -> Color {
        let arr = rgbAccents
        let base = arr[((index % arr.count) + arr.count) % arr.count]
        return base.scaled(by: max(0.14, min(1.15, intensity)))
    }

    /// Smooth ramp color for plasma, fire, fractals, metaballs, and heat maps.
    func ramp(_ t: Double) -> Color {
        let v = max(0.0, min(1.0, t))
        switch self {
        case .ega:
            if v < 0.25 {
                return PaletteRGB(r: 0.02, g: 0.02, b: 0.25).mixed(with: PaletteRGB(r: 0.0, g: 0.45, b: 0.90), t: v * 4).color()
            } else if v < 0.5 {
                return PaletteRGB(r: 0.0, g: 0.45, b: 0.90).mixed(with: PaletteRGB(r: 0.15, g: 0.92, b: 0.75), t: (v - 0.25) * 4).color()
            } else if v < 0.75 {
                return PaletteRGB(r: 0.15, g: 0.92, b: 0.75).mixed(with: PaletteRGB(r: 1.0, g: 0.72, b: 0.15), t: (v - 0.5) * 4).color()
            } else {
                return PaletteRGB(r: 1.0, g: 0.72, b: 0.15).mixed(with: PaletteRGB(r: 1.0, g: 1.0, b: 0.95), t: (v - 0.75) * 4).color()
            }
        case .amber:
            return PaletteRGB(r: 0.14, g: 0.06, b: 0.0).mixed(with: PaletteRGB(r: 1.0, g: 0.88, b: 0.48), t: v * v * 0.35 + v * 0.65).color()
        case .phosphor:
            return PaletteRGB(r: 0.01, g: 0.10, b: 0.02).mixed(with: PaletteRGB(r: 0.78, g: 1.0, b: 0.80), t: v * v * 0.35 + v * 0.65).color()
        case .mono:
            let g = 0.06 + v * 0.94
            return Color(white: g)
        }
    }

    var appleQuadrantsRGBA: [(UInt8, UInt8, UInt8)] {
        switch self {
        case .ega:
            [
                (255, 85, 85),
                (85, 255, 85),
                (85, 85, 255),
                (255, 255, 85)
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
                (Color(red: 1.0 / 3.0, green: 1, blue: 1), Color(red: 0, green: 2.0 / 3.0, blue: 2.0 / 3.0), Color(red: 0, green: 0.30, blue: 0.38)),
                (Color(red: 1, green: 1.0 / 3.0, blue: 1), Color(red: 2.0 / 3.0, green: 0, blue: 2.0 / 3.0), Color(red: 0.36, green: 0, blue: 0.36)),
                (Color(red: 1, green: 1, blue: 1.0 / 3.0), Color(red: 0.72, green: 0.60, blue: 0), Color(red: 0.36, green: 0.28, blue: 0))
            ]
        case .amber:
            [
                (Color(red: 1.0, green: 0.76, blue: 0.20), Color(red: 0.70, green: 0.44, blue: 0.04), Color(red: 0.34, green: 0.19, blue: 0.0)),
                (Color(red: 0.90, green: 0.56, blue: 0.08), Color(red: 0.56, green: 0.32, blue: 0.02), Color(red: 0.26, green: 0.14, blue: 0.0)),
                (Color(red: 1.0, green: 0.86, blue: 0.42), Color(red: 0.74, green: 0.50, blue: 0.08), Color(red: 0.36, green: 0.22, blue: 0.02))
            ]
        case .phosphor:
            [
                (Color(red: 0.42, green: 1.0, blue: 0.46), Color(red: 0.16, green: 0.66, blue: 0.22), Color(red: 0.06, green: 0.30, blue: 0.09)),
                (Color(red: 0.22, green: 0.84, blue: 0.30), Color(red: 0.10, green: 0.50, blue: 0.16), Color(red: 0.04, green: 0.22, blue: 0.07)),
                (Color(red: 0.68, green: 1.0, blue: 0.70), Color(red: 0.24, green: 0.72, blue: 0.28), Color(red: 0.08, green: 0.34, blue: 0.11))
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
    var pack: ScreensaverPack = .featured
    var mode: ScreensaverMode = .pipes3D
    var renderMode: RenderMode = .hiDef
    var displayAspect: DisplayAspect = .fill
    var filterMode: RetroFilterMode = .off
    var speed: StarSpeed = .normal
    var density: StarDensity = .normal
    var palette: DisplayPalette = .ega
    var scanlines = false
    var sound: AmbientSoundMode = .off
    var clockFormat: ClockFormat = .off
    var autoCycle: AutoCycleInterval = .off
    var sleepTimer: SleepTimerOption = .off
    var saverOptions = SaverOptions()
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

/// Deterministic fast PRNG for reproducible procedural scenes without mutating global state.
struct RetroRNG {
    var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func nextUnit() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 11) / Double(1 << 53)
    }

    mutating func nextInt(_ bound: Int) -> Int {
        guard bound > 0 else { return 0 }
        return Int(nextUnit() * Double(bound)) % bound
    }
}

enum StarSimulation {
    static let minimumRadialClearance: Double = 0.09

    static let stars: [Star] = {
        var rng = RetroRNG(seed: 0x5EED_CAFE_1995)
        return (0..<540).map { _ in
            var x = rng.nextUnit() * 2 - 1
            var y = rng.nextUnit() * 2 - 1
            let r = hypot(x, y)
            if r < minimumRadialClearance {
                let angle = rng.nextUnit() * .pi * 2
                x = cos(angle) * 0.10
                y = sin(angle) * 0.10
            }
            return Star(x: x, y: y, z0: rng.nextUnit())
        }
    }()

    static let applesLow: [Star] = stars.prefix(28).sorted { $0.z0 < $1.z0 }
    static let applesNormal: [Star] = stars.prefix(48).sorted { $0.z0 < $1.z0 }
    static let applesHigh: [Star] = stars.prefix(72).sorted { $0.z0 < $1.z0 }

    static let mystifyPolygons: [[MystifyVertex]] = {
        var rng = RetroRNG(seed: 0x1992_3110_BEEF)
        return (0..<3).map { _ in
            (0..<4).map { _ in
                let speedX = (0.95 + rng.nextUnit() * 0.75) * (rng.nextUnit() < 0.5 ? -1 : 1)
                let speedY = (0.95 + rng.nextUnit() * 0.75) * (rng.nextUnit() < 0.5 ? -1 : 1)
                return MystifyVertex(
                    x0: rng.nextUnit() * 2.0,
                    y0: rng.nextUnit() * 2.0,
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
