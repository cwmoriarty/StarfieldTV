package com.cwm.starfieldtv

import android.content.Context
import android.content.SharedPreferences
import java.util.Calendar
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

enum class ScreensaverPack(val label: String) {
    ALL("All (59)"),
    CORE("Core (4)"),
    WIN95_GL("Win95 3D (5)"),
    CLASSICS("90s Pack (50)");

    val modes: List<ScreensaverMode>
        get() = when (this) {
            ALL -> ScreensaverMode.entries
            CORE -> ScreensaverMode.entries.filter { it.pack == CORE }
            WIN95_GL -> ScreensaverMode.entries.filter { it.pack == WIN95_GL }
            CLASSICS -> ScreensaverMode.entries.filter { it.pack == CLASSICS }
        }

    fun stepped(delta: Int): ScreensaverPack {
        val all = entries
        val offset = ((ordinal + delta) % all.size + all.size) % all.size
        return all[offset]
    }

    companion object {
        fun fromStored(value: String?): ScreensaverPack =
            entries.firstOrNull { it.name == value || it.label == value } ?: ALL
    }
}

enum class ScreensaverMode(val label: String, val pack: ScreensaverPack = ScreensaverPack.CLASSICS) {
    // Core (4)
    STARFIELD("Starfield", ScreensaverPack.CORE),
    WARP_DRIVE("Warp Drive", ScreensaverPack.CORE),
    FLYING_APPLES("Flying Apples", ScreensaverPack.CORE),
    MYSTIFY("Mystify", ScreensaverPack.CORE),

    // Windows 95 OpenGL 3D (5)
    PIPES_3D("3D Pipes", ScreensaverPack.WIN95_GL),
    MAZE_3D("3D Maze", ScreensaverPack.WIN95_GL),
    FLOWER_BOX_3D("3D FlowerBox", ScreensaverPack.WIN95_GL),
    FLYING_OBJECTS_3D("3D Flying Objects", ScreensaverPack.WIN95_GL),
    TEXT_3D("3D Text", ScreensaverPack.WIN95_GL),

    // 1991–1998 Classics Group A (25)
    BEZIER("Bézier"),
    MARQUEE("Marquee"),
    FISH_TANK("Fish Tank"),
    MOIRE("Moiré"),
    KALEIDOSCOPE("Kaleidoscope"),
    GAME_OF_LIFE("Game of Life"),
    PLASMA("Plasma"),
    FIREWORKS("Fireworks"),
    TUNNEL_3D("3D Tunnel"),
    LISSAJOUS("Lissajous"),
    FIRE("Fire"),
    RAIN("Rain"),
    SNOWFALL("Snowfall"),
    LIGHTNING("Lightning"),
    SPIROGRAPH("Spirograph"),
    RADAR("Radar"),
    BOUNCING_CLOCK("Bouncing Clock"),
    RASTER_BARS("Raster Bars"),
    RIBBONS("Ribbons"),
    SPIRAL("Spiral"),
    SWIRL("Swirl"),
    WAVES("Waves"),
    CHECKERBOARD("Checkerboard"),
    GRID_FLIGHT("Grid Flight"),
    STARBURST("Starburst"),

    // 1991–1998 Classics Group B (25)
    METABALLS("Metaballs"),
    JULIA("Julia"),
    MANDELBROT("Mandelbrot"),
    SIERPINSKI("Sierpinski"),
    DRAGON_CURVE("Dragon Curve"),
    FRACTAL_TREE("Fractal Tree"),
    KOCH_SNOWFLAKE("Koch Snowflake"),
    HOPALONG("Hopalong"),
    LORENZ("Lorenz"),
    ROSSLER("Rössler"),
    HARMONOGRAPH("Harmonograph"),
    PENDULUM_WAVE("Pendulum Wave"),
    ORBITS("Orbits"),
    HELIX("Helix"),
    CUBE_FIELD("Cube Field"),
    CITY_SKYLINE("City Skyline"),
    RAINDROPS_GLASS("Window Rain"),
    BOUNCE_BALL("Bounce Ball"),
    BREAKOUT("Breakout"),
    PONG("Pong"),
    SNAKE("Snake"),
    LANGTONS_ANT("Langton's Ant"),
    CIRCUIT("Circuit"),
    SONAR("Sonar"),
    TV_STATIC("TV Static");

    fun stepped(delta: Int, inPack: ScreensaverPack = ScreensaverPack.ALL): ScreensaverMode {
        val pool = inPack.modes
        if (pool.isEmpty()) return this
        val idx = pool.indexOf(this)
        if (idx < 0) return pool[0]
        val offset = ((idx + delta) % pool.size + pool.size) % pool.size
        return pool[offset]
    }

    companion object {
        fun fromStored(value: String?): ScreensaverMode =
            entries.firstOrNull { it.name == value || it.label == value } ?: STARFIELD
    }
}

enum class StarSpeed(val label: String, val multiplier: Double) {
    SLOW("0.5×", 0.5),
    NORMAL("1.0×", 1.0),
    FAST("1.5×", 1.5),
    HYPER("2.0×", 2.0);

    fun stepped(delta: Int, wrap: Boolean = false): StarSpeed {
        val all = entries
        if (wrap) {
            val offset = ((ordinal + delta) % all.size + all.size) % all.size
            return all[offset]
        }
        val clamped = (ordinal + delta).coerceIn(0, all.lastIndex)
        return all[clamped]
    }

    companion object {
        fun fromStored(value: String?): StarSpeed =
            entries.firstOrNull { it.name == value || it.label == value } ?: NORMAL
    }
}

enum class StarDensity(val label: String, val starCount: Int, val mystifyPolygonCount: Int) {
    LOW("Low", 180, 1),
    NORMAL("Normal", 360, 2),
    HIGH("High", 540, 3);

    fun stepped(delta: Int): StarDensity {
        val all = entries
        val offset = ((ordinal + delta) % all.size + all.size) % all.size
        return all[offset]
    }

    companion object {
        fun fromStored(value: String?): StarDensity =
            entries.firstOrNull { it.name == value || it.label == value } ?: NORMAL
    }
}

enum class ClockCorner {
    BOTTOM_END,
    BOTTOM_START,
    TOP_END,
    TOP_START
}

data class ClockPlacement(
    val corner: ClockCorner,
    val offsetX: Float,
    val offsetY: Float
)

enum class ClockFormat(val label: String) {
    OFF("Off"),
    TWELVE_HOUR("12-Hour"),
    TWENTY_FOUR_HOUR("24-Hour");

    fun stepped(delta: Int): ClockFormat {
        val all = entries
        val offset = ((ordinal + delta) % all.size + all.size) % all.size
        return all[offset]
    }

    fun formatted(hour24: Int, minute: Int): String {
        val minuteText = if (minute < 10) "0$minute" else "$minute"
        return when (this) {
            OFF -> ""
            TWELVE_HOUR -> {
                val hour12 = if (hour24 % 12 == 0) 12 else hour24 % 12
                val period = if (hour24 < 12) "AM" else "PM"
                "$hour12:$minuteText $period"
            }
            TWENTY_FOUR_HOUR -> {
                val hourText = if (hour24 < 10) "0$hour24" else "$hour24"
                "$hourText:$minuteText"
            }
        }
    }

    fun formatted(epochMillis: Long): String {
        if (this == OFF) return ""
        val cal = Calendar.getInstance().apply { timeInMillis = epochMillis }
        return formatted(cal.get(Calendar.HOUR_OF_DAY), cal.get(Calendar.MINUTE))
    }

    companion object {
        fun fromStored(value: String?): ClockFormat =
            entries.firstOrNull { it.name == value || it.label == value } ?: OFF

        /** Rotates anchor corner every 3 minutes and nudges pixel offset every minute to prevent OLED wear. */
        fun oledSafePlacement(epochMillis: Long): ClockPlacement {
            val epochMinutes = max(0L, epochMillis / 60_000L)
            val cornerSlot = ((epochMinutes / 3L) % 4L).toInt()
            val subShift = ((epochMinutes % 3L) - 1L).toFloat() * 8f

            return when (cornerSlot) {
                0 -> ClockPlacement(ClockCorner.BOTTOM_END, -8f + subShift, -4f + subShift)
                1 -> ClockPlacement(ClockCorner.BOTTOM_START, 8f - subShift, -4f + subShift)
                2 -> ClockPlacement(ClockCorner.TOP_END, -8f + subShift, 4f - subShift)
                else -> ClockPlacement(ClockCorner.TOP_START, 8f - subShift, 4f - subShift)
            }
        }
    }
}

enum class AutoCycleInterval(val label: String, val seconds: Int?) {
    OFF("Off", null),
    ONE_MINUTE("1 min", 60),
    FIVE_MINUTES("5 min", 300),
    FIFTEEN_MINUTES("15 min", 900);

    fun stepped(delta: Int): AutoCycleInterval {
        val all = entries
        val offset = ((ordinal + delta) % all.size + all.size) % all.size
        return all[offset]
    }

    companion object {
        fun fromStored(value: String?): AutoCycleInterval =
            entries.firstOrNull { it.name == value || it.label == value } ?: OFF
    }
}

data class MystifyTrailColors(
    val lead: Int,
    val mid: Int,
    val tail: Int
)

enum class DisplayPalette(
    val label: String,
    val starHorizon: Int,
    val starFar: Int,
    val starMid: Int,
    val starNear: Int,
    val appleQuadsArgb: IntArray,
    val mystifyTrails: List<MystifyTrailColors>,
    val titleBarBackground: Int,
    val titleBarText: Int,
    val borderOuter: Int,
    val borderInner: Int,
    val primaryText: Int,
    val secondaryText: Int,
    val accent: Int,
    val focusBackground: Int,
    val focusText: Int
) {
    EGA(
        label = "EGA Classic",
        starHorizon = 0xFF2E2E2E.toInt(),
        starFar = 0xFF555555.toInt(),
        starMid = 0xFFAAAAAA.toInt(),
        starNear = 0xFFFFFFFF.toInt(),
        appleQuadsArgb = intArrayOf(
            0xFFFF5555.toInt(),
            0xFF55FF55.toInt(),
            0xFF5555FF.toInt(),
            0xFFFFFF55.toInt()
        ),
        mystifyTrails = listOf(
            MystifyTrailColors(0xFF55FFFF.toInt(), 0xFF00AAAA.toInt(), 0xFF004D61.toInt()),
            MystifyTrailColors(0xFFFF55FF.toInt(), 0xFFAA00AA.toInt(), 0xFF5C005C.toInt()),
            MystifyTrailColors(0xFFFFFF55.toInt(), 0xFFAAAA00.toInt(), 0xFF5C5C00.toInt())
        ),
        titleBarBackground = 0xFF0000AA.toInt(),
        titleBarText = 0xFFFFFFFF.toInt(),
        borderOuter = 0xFF55FFFF.toInt(),
        borderInner = 0xFF0000AA.toInt(),
        primaryText = 0xFF55FFFF.toInt(),
        secondaryText = 0xFFAAAAAA.toInt(),
        accent = 0xFFFFFF55.toInt(),
        focusBackground = 0xFF0000AA.toInt(),
        focusText = 0xFFFFFFFF.toInt()
    ),
    AMBER(
        label = "Amber CRT",
        starHorizon = 0xFF381F00.toInt(),
        starFar = 0xFF754200.toInt(),
        starMid = 0xFFC77A0A.toInt(),
        starNear = 0xFFFFBD2E.toInt(),
        appleQuadsArgb = intArrayOf(
            0xFFFFC233.toInt(),
            0xFFE08F0F.toInt(),
            0xFFB26605.toInt(),
            0xFFF5A81E.toInt()
        ),
        mystifyTrails = listOf(
            MystifyTrailColors(0xFFFFD159.toInt(), 0xFFC77A0A.toInt(), 0xFF5C3400.toInt()),
            MystifyTrailColors(0xFFFFAA24.toInt(), 0xFF9E5805.toInt(), 0xFF4A2800.toInt()),
            MystifyTrailColors(0xFFFFE085.toInt(), 0xFFB86B08.toInt(), 0xFF543000.toInt())
        ),
        titleBarBackground = 0xFF8C4A00.toInt(),
        titleBarText = 0xFFFFE6A3.toInt(),
        borderOuter = 0xFFFFBD2E.toInt(),
        borderInner = 0xFF754200.toInt(),
        primaryText = 0xFFFFBD2E.toInt(),
        secondaryText = 0xFFB8781F.toInt(),
        accent = 0xFFFFE6A3.toInt(),
        focusBackground = 0xFF8C4A00.toInt(),
        focusText = 0xFFFFFFFF.toInt()
    ),
    PHOSPHOR(
        label = "Green CRT",
        starHorizon = 0xFF082E0D.toInt(),
        starFar = 0xFF0F611A.toInt(),
        starMid = 0xFF24B838.toInt(),
        starNear = 0xFF66FF73.toInt(),
        appleQuadsArgb = intArrayOf(
            0xFF73FF80.toInt(),
            0xFF38DC4C.toInt(),
            0xFF1AA32E.toInt(),
            0xFF57F066.toInt()
        ),
        mystifyTrails = listOf(
            MystifyTrailColors(0xFF66FF73.toInt(), 0xFF1EB330.toInt(), 0xFF0B4D14.toInt()),
            MystifyTrailColors(0xFF99FF9E.toInt(), 0xFF2EC73E.toInt(), 0xFF105C19.toInt()),
            MystifyTrailColors(0xFF3DE052.toInt(), 0xFF158F24.toInt(), 0xFF083D0F.toInt())
        ),
        titleBarBackground = 0xFF0F611A.toInt(),
        titleBarText = 0xFFD9FFDC.toInt(),
        borderOuter = 0xFF66FF73.toInt(),
        borderInner = 0xFF0F611A.toInt(),
        primaryText = 0xFF66FF73.toInt(),
        secondaryText = 0xFF2EA03F.toInt(),
        accent = 0xFFD9FFDC.toInt(),
        focusBackground = 0xFF0F611A.toInt(),
        focusText = 0xFFFFFFFF.toInt()
    ),
    MONO(
        label = "Mono White",
        starHorizon = 0xFF2E2E2E.toInt(),
        starFar = 0xFF555555.toInt(),
        starMid = 0xFFAAAAAA.toInt(),
        starNear = 0xFFFFFFFF.toInt(),
        appleQuadsArgb = intArrayOf(
            0xFFFFFFFF.toInt(),
            0xFFCCCCCC.toInt(),
            0xFF999999.toInt(),
            0xFFE6E6E6.toInt()
        ),
        mystifyTrails = listOf(
            MystifyTrailColors(0xFFFFFFFF.toInt(), 0xFFA6A6A6.toInt(), 0xFF474747.toInt()),
            MystifyTrailColors(0xFFD9D9D9.toInt(), 0xFF858585.toInt(), 0xFF383838.toInt()),
            MystifyTrailColors(0xFFB8B8B8.toInt(), 0xFF6B6B6B.toInt(), 0xFF2B2B2B.toInt())
        ),
        titleBarBackground = 0xFF444444.toInt(),
        titleBarText = 0xFFFFFFFF.toInt(),
        borderOuter = 0xFFE6E6E6.toInt(),
        borderInner = 0xFF555555.toInt(),
        primaryText = 0xFFE6E6E6.toInt(),
        secondaryText = 0xFF999999.toInt(),
        accent = 0xFFFFFFFF.toInt(),
        focusBackground = 0xFF444444.toInt(),
        focusText = 0xFFFFFFFF.toInt()
    );

    fun stepped(delta: Int): DisplayPalette {
        val all = entries
        val offset = ((ordinal + delta) % all.size + all.size) % all.size
        return all[offset]
    }

    val rgbAccents: IntArray
        get() = when (this) {
            EGA -> intArrayOf(
                0xFF40EAF5.toInt(), // Cyan
                0xFFF5524C.toInt(), // Red
                0xFF4CF066.toInt(), // Green
                0xFFFAE647.toInt(), // Yellow
                0xFFF25CF2.toInt(), // Magenta
                0xFF6B9EFF.toInt()  // Sky blue
            )
            AMBER -> intArrayOf(
                0xFFFFC738.toInt(),
                0xFFE08A0F.toInt(),
                0xFFFFE075.toInt(),
                0xFFBD6B0A.toInt(),
                0xFFF5A824.toInt(),
                0xFF945205.toInt()
            )
            PHOSPHOR -> intArrayOf(
                0xFF66FF73.toInt(),
                0xFF2EC742.toInt(),
                0xFFB3FFB8.toInt(),
                0xFF1A942E.toInt(),
                0xFF47E65C.toInt(),
                0xFF146B1F.toInt()
            )
            MONO -> intArrayOf(
                0xFFFFFFFF.toInt(),
                0xFFD1D1D1.toInt(),
                0xFFADADAD.toInt(),
                0xFFEBEBEB.toInt(),
                0xFF8A8A8A.toInt(),
                0xFFC2C2C2.toInt()
            )
        }

    fun shaded(index: Int, intensity: Double, alpha: Double = 1.0): Int {
        val arr = rgbAccents
        val base = arr[((index % arr.size) + arr.size) % arr.size]
        val k = intensity.coerceIn(0.14, 1.15)
        val r = (((base ushr 16) and 0xFF) * k).toInt().coerceIn(0, 255)
        val g = (((base ushr 8) and 0xFF) * k).toInt().coerceIn(0, 255)
        val b = ((base and 0xFF) * k).toInt().coerceIn(0, 255)
        val a = (alpha.coerceIn(0.0, 1.0) * 255.0).toInt().coerceIn(0, 255)
        return (a shl 24) or (r shl 16) or (g shl 8) or b
    }

    fun ramp(t: Double): Int {
        val v = t.coerceIn(0.0, 1.0)
        fun mix(c1: Int, c2: Int, f: Double): Int {
            val r = (((c1 ushr 16) and 0xFF) + (((c2 ushr 16) and 0xFF) - ((c1 ushr 16) and 0xFF)) * f).toInt().coerceIn(0, 255)
            val g = (((c1 ushr 8) and 0xFF) + (((c2 ushr 8) and 0xFF) - ((c1 ushr 8) and 0xFF)) * f).toInt().coerceIn(0, 255)
            val b = ((c1 and 0xFF) + ((c2 and 0xFF) - (c1 and 0xFF)) * f).toInt().coerceIn(0, 255)
            return (0xFF shl 24) or (r shl 16) or (g shl 8) or b
        }
        return when (this) {
            EGA -> when {
                v < 0.25 -> mix(0xFF050540.toInt(), 0xFF0073E6.toInt(), v * 4.0)
                v < 0.50 -> mix(0xFF0073E6.toInt(), 0xFF26EBBE.toInt(), (v - 0.25) * 4.0)
                v < 0.75 -> mix(0xFF26EBBE.toInt(), 0xFFFFB826.toInt(), (v - 0.50) * 4.0)
                else -> mix(0xFFFFB826.toInt(), 0xFFFFFEF2.toInt(), (v - 0.75) * 4.0)
            }
            AMBER -> mix(0xFF240F00.toInt(), 0xFFFFE07A.toInt(), v * v * 0.35 + v * 0.65)
            PHOSPHOR -> mix(0xFF031A05.toInt(), 0xFFC7FFCC.toInt(), v * v * 0.35 + v * 0.65)
            MONO -> {
                val g = ((0.06 + v * 0.94) * 255.0).toInt().coerceIn(0, 255)
                (0xFF shl 24) or (g shl 16) or (g shl 8) or g
            }
        }
    }

    companion object {
        fun fromStored(value: String?): DisplayPalette =
            entries.firstOrNull { it.name == value || it.label == value } ?: EGA
    }
}

data class SettingsSnapshot(
    val pack: ScreensaverPack = ScreensaverPack.ALL,
    val mode: ScreensaverMode = ScreensaverMode.STARFIELD,
    val speed: StarSpeed = StarSpeed.NORMAL,
    val density: StarDensity = StarDensity.NORMAL,
    val palette: DisplayPalette = DisplayPalette.EGA,
    val scanlines: Boolean = false,
    val clockFormat: ClockFormat = ClockFormat.OFF,
    val autoCycle: AutoCycleInterval = AutoCycleInterval.OFF,
    val paused: Boolean = false
)

object StarfieldPreferences {
    private const val PREFS_NAME = "starfieldtv_prefs"
    private const val KEY_PACK = "pack"
    private const val KEY_MODE = "mode"
    private const val KEY_SPEED = "speed"
    private const val KEY_DENSITY = "density"
    private const val KEY_PALETTE = "palette"
    private const val KEY_SCANLINES = "scanlines"
    private const val KEY_CLOCK = "clockFormat"
    private const val KEY_AUTO_CYCLE = "autoCycle"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun load(context: Context): SettingsSnapshot {
        val p = prefs(context)
        return SettingsSnapshot(
            pack = ScreensaverPack.fromStored(p.getString(KEY_PACK, null)),
            mode = ScreensaverMode.fromStored(p.getString(KEY_MODE, null)),
            speed = StarSpeed.fromStored(p.getString(KEY_SPEED, null)),
            density = StarDensity.fromStored(p.getString(KEY_DENSITY, null)),
            palette = DisplayPalette.fromStored(p.getString(KEY_PALETTE, null)),
            scanlines = p.getBoolean(KEY_SCANLINES, false),
            clockFormat = ClockFormat.fromStored(p.getString(KEY_CLOCK, null)),
            autoCycle = AutoCycleInterval.fromStored(p.getString(KEY_AUTO_CYCLE, null)),
            paused = false
        )
    }

    fun save(context: Context, snapshot: SettingsSnapshot) {
        prefs(context).edit()
            .putString(KEY_PACK, snapshot.pack.name)
            .putString(KEY_MODE, snapshot.mode.name)
            .putString(KEY_SPEED, snapshot.speed.name)
            .putString(KEY_DENSITY, snapshot.density.name)
            .putString(KEY_PALETTE, snapshot.palette.name)
            .putBoolean(KEY_SCANLINES, snapshot.scanlines)
            .putString(KEY_CLOCK, snapshot.clockFormat.name)
            .putString(KEY_AUTO_CYCLE, snapshot.autoCycle.name)
            .apply()
    }
}

class RetroRng(seed: Long) {
    private var state: Long = if (seed == 0L) -7046029254386353131L else seed

    fun nextUnit(): Double {
        state = state * 6364136223846793005L + 1442695040888963407L
        val bits = state ushr 11
        return bits.toDouble() / 9007199254740992.0
    }

    fun nextInt(bound: Int): Int {
        if (bound <= 0) return 0
        return (nextUnit() * bound).toInt().coerceIn(0, bound - 1)
    }
}

data class ClockTick(
    val elapsed: Double,
    val activeSpeed: Double
)

/** Advances simulation time smoothly with pause/resume continuity, thruster velocity ramping, and Reduce Motion capping. */
class StarfieldClock(
    initialElapsed: Double = 0.0,
    initialSpeed: Double = 1.0
) {
    private var lastTimestampSec: Double? = null
    private var elapsed: Double = initialElapsed
    private var currentSpeed: Double = initialSpeed

    fun advance(
        timestampSec: Double,
        targetSpeed: Double,
        reduceMotion: Boolean,
        paused: Boolean
    ): ClockTick {
        val desiredSpeed = if (reduceMotion) min(targetSpeed, 0.35) else targetSpeed
        val previous = lastTimestampSec
        if (previous == null) {
            lastTimestampSec = timestampSec
            currentSpeed = desiredSpeed
            return ClockTick(elapsed, currentSpeed)
        }
        val dt = (timestampSec - previous).coerceIn(0.0, 0.1)
        lastTimestampSec = timestampSec

        if (!paused && dt > 0.0) {
            val alpha = 1.0 - exp(-dt * 5.5)
            currentSpeed += (desiredSpeed - currentSpeed) * alpha
            elapsed += dt * currentSpeed * 0.24
        }
        return ClockTick(elapsed, currentSpeed)
    }
}

data class Star(
    val x: Double,
    val y: Double,
    val z0: Double
)

data class MystifyVertex(
    val x0: Double,
    val y0: Double,
    val vx: Double,
    val vy: Double
)

object StarSimulation {
    val stars: List<Star> = generateStars(540, 0x57A4F1E1L, spread = 1.0)
    val applesLow: List<Star> = generateStars(18, 0xA991E001L, spread = 0.85)
    val applesNormal: List<Star> = generateStars(32, 0xA991E002L, spread = 0.85)
    val applesHigh: List<Star> = generateStars(50, 0xA991E003L, spread = 0.85)

    val mystifyPolygons: List<List<MystifyVertex>> = listOf(
        listOf(
            MystifyVertex(0.14, 0.22, 0.31, 0.23),
            MystifyVertex(0.78, 0.18, -0.25, 0.34),
            MystifyVertex(0.62, 0.81, -0.29, -0.27),
            MystifyVertex(0.21, 0.74, 0.36, -0.21)
        ),
        listOf(
            MystifyVertex(0.85, 0.30, -0.27, 0.29),
            MystifyVertex(0.42, 0.12, 0.33, 0.24),
            MystifyVertex(0.16, 0.64, 0.26, -0.32),
            MystifyVertex(0.72, 0.88, -0.35, -0.22)
        ),
        listOf(
            MystifyVertex(0.32, 0.48, 0.28, -0.31),
            MystifyVertex(0.68, 0.26, -0.32, 0.22),
            MystifyVertex(0.82, 0.72, -0.24, -0.28),
            MystifyVertex(0.28, 0.84, 0.31, 0.26)
        )
    )

    val appleMask: List<String> = listOf(
        "..........###...",
        ".........####...",
        ".........###....",
        "........##......",
        "...####...####..",
        "..############..",
        ".##############.",
        ".############...",
        "############....",
        "############....",
        "############....",
        "############....",
        ".############...",
        ".##############.",
        "..#############.",
        "..############..",
        "...###########..",
        "....####..###..."
    )

    private fun generateStars(count: Int, seed: Long, spread: Double): List<Star> {
        var state = seed and 0xFFFFFFFFL
        fun nextUnit(): Double {
            state = (state * 1664525L + 1013904223L) and 0xFFFFFFFFL
            return state.toDouble() / 4294967296.0
        }

        val out = ArrayList<Star>(count)
        while (out.size < count) {
            val x = (nextUnit() * 2.0 - 1.0) * spread
            val y = (nextUnit() * 2.0 - 1.0) * spread
            if (hypot(x, y) < 0.09) continue
            out.add(Star(x = x, y = y, z0 = nextUnit()))
        }
        out.sortBy { it.z0 }
        return out
    }

    /** Binary search for the first star whose z0 + progress >= 1.0 (for painter's-order back-to-front draw). */
    fun depthSplitIndex(items: List<Star>, progress: Double): Int {
        val threshold = 1.0 - progress
        var low = 0
        var high = items.size
        while (low < high) {
            val mid = (low + high) ushr 1
            if (items[mid].z0 < threshold) {
                low = mid + 1
            } else {
                high = mid
            }
        }
        return low
    }

    fun triangleBounce(value: Double): Double {
        val mod = ((value % 2.0) + 2.0) % 2.0
        return if (mod <= 1.0) mod else 2.0 - mod
    }

    fun horizonAlpha(z: Double): Float = when {
        z > 0.96 -> 0.20f
        z > 0.92 -> 0.45f
        z > 0.86 -> 0.75f
        else -> 1.0f
    }

    fun applesFor(density: StarDensity): List<Star> = when (density) {
        StarDensity.LOW -> applesLow
        StarDensity.NORMAL -> applesNormal
        StarDensity.HIGH -> applesHigh
    }
}
