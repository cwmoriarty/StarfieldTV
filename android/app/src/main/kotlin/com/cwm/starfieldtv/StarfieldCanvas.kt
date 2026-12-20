package com.cwm.starfieldtv

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.provider.Settings
import android.view.Choreographer
import android.view.View
import androidx.compose.foundation.Canvas as ComposeCanvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color as ComposeColor
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** Zero-allocation 2D renderer shared by MainActivity (Compose) and StarfieldDreamService (View). */
class StarfieldRenderer {
    private val fillPaint = Paint().apply {
        style = Paint.Style.FILL
        isAntiAlias = false
    }
    private val strokePaint = Paint().apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.BUTT
        strokeJoin = Paint.Join.MITER
        isAntiAlias = true
    }
    private val bitmapPaint = Paint().apply {
        isFilterBitmap = false
        isAntiAlias = false
        isDither = false
    }
    private val scanlinePaint = Paint().apply {
        style = Paint.Style.FILL
        color = Color.argb(92, 0, 0, 0)
        isAntiAlias = false
    }
    private val pathA = Path()
    private val pathB = Path()
    private val pathC = Path()
    private val pathD = Path()
    private val srcRect = Rect(0, 0, 16, 18)
    private val dstRect = RectF()

    fun draw(
        canvas: Canvas,
        width: Float,
        height: Float,
        elapsed: Double,
        activeSpeed: Double,
        mode: ScreensaverMode,
        density: StarDensity,
        palette: DisplayPalette,
        scanlines: Boolean,
        clockText: String = ""
    ) {
        if (width <= 0f || height <= 0f) return
        canvas.drawColor(Color.BLACK)

        val progress = ((elapsed % 1.0) + 1.0) % 1.0
        val cx = width * 0.5f
        val cy = height * 0.5f
        val scaleX = width * 0.52f
        val scaleY = height * 0.52f

        when (mode) {
            ScreensaverMode.STARFIELD ->
                drawStarfield(canvas, width, height, cx, cy, scaleX, scaleY, progress, density, palette)
            ScreensaverMode.WARP_DRIVE ->
                drawWarp(canvas, width, height, cx, cy, scaleX, scaleY, progress, activeSpeed, density, palette)
            ScreensaverMode.FLYING_APPLES ->
                drawApples(canvas, width, height, cx, cy, scaleX, scaleY, progress, density, palette)
            ScreensaverMode.MYSTIFY ->
                drawMystify(canvas, width, height, elapsed, density, palette)

            ScreensaverMode.PIPES_3D ->
                Retro3DEngine.drawPipes(canvas, width, height, elapsed, density, palette)
            ScreensaverMode.MAZE_3D ->
                Retro3DEngine.drawMaze(canvas, width, height, elapsed, density, palette)
            ScreensaverMode.FLOWER_BOX_3D ->
                Retro3DEngine.drawFlowerBox(canvas, width, height, elapsed, density, palette)
            ScreensaverMode.FLYING_OBJECTS_3D ->
                Retro3DEngine.drawFlyingObjects(canvas, width, height, elapsed, density, palette)
            ScreensaverMode.TEXT_3D ->
                Retro3DEngine.drawText3D(canvas, width, height, elapsed, clockText.ifEmpty { "STARFIELD" }, palette)

            ScreensaverMode.BEZIER, ScreensaverMode.MARQUEE, ScreensaverMode.FISH_TANK,
            ScreensaverMode.MOIRE, ScreensaverMode.KALEIDOSCOPE, ScreensaverMode.GAME_OF_LIFE,
            ScreensaverMode.PLASMA, ScreensaverMode.FIREWORKS, ScreensaverMode.TUNNEL_3D,
            ScreensaverMode.LISSAJOUS, ScreensaverMode.FIRE, ScreensaverMode.RAIN,
            ScreensaverMode.SNOWFALL, ScreensaverMode.LIGHTNING, ScreensaverMode.SPIROGRAPH,
            ScreensaverMode.RADAR, ScreensaverMode.BOUNCING_CLOCK, ScreensaverMode.RASTER_BARS,
            ScreensaverMode.RIBBONS, ScreensaverMode.SPIRAL, ScreensaverMode.SWIRL,
            ScreensaverMode.WAVES, ScreensaverMode.CHECKERBOARD, ScreensaverMode.GRID_FLIGHT,
            ScreensaverMode.STARBURST ->
                RetroClassicsA.draw(mode, canvas, width, height, elapsed, density, palette, clockText)

            else ->
                RetroClassicsB.draw(mode, canvas, width, height, elapsed, density, palette)
        }

        if (scanlines) {
            var y = 2f
            while (y < height) {
                canvas.drawRect(0f, y, width, y + 2f, scanlinePaint)
                y += 4f
            }
        }
    }

    private fun drawStarfield(
        canvas: Canvas,
        width: Float,
        height: Float,
        cx: Float,
        cy: Float,
        scaleX: Float,
        scaleY: Float,
        progress: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        pathA.rewind()
        pathB.rewind()
        pathC.rewind()
        pathD.rewind()

        val count = min(density.starCount, StarSimulation.stars.size)
        for (i in 0 until count) {
            val star = StarSimulation.stars[i]
            val travel = (star.z0 + progress) % 1.0
            val z = max(0.01, 1.0 - travel)
            val p = 1.0 / z
            val px = floor(cx + star.x * scaleX * p).toFloat()
            val py = floor(cy + star.y * scaleY * p).toFloat()
            if (px < -6f || px > width + 6f || py < -6f || py > height + 6f) continue

            when {
                z > 0.88 -> pathA.addRect(px, py, px + 1.5f, py + 1.5f, Path.Direction.CW)
                z > 0.68 -> pathB.addRect(px, py, px + 2.5f, py + 2.5f, Path.Direction.CW)
                z > 0.36 -> pathC.addRect(px, py, px + 3.5f, py + 3.5f, Path.Direction.CW)
                else -> {
                    val sz = if (z < 0.16) 6.5f else 4.5f
                    pathD.addRect(px, py, px + sz, py + sz, Path.Direction.CW)
                }
            }
        }

        fillPaint.color = palette.starHorizon
        canvas.drawPath(pathA, fillPaint)
        fillPaint.color = palette.starFar
        canvas.drawPath(pathB, fillPaint)
        fillPaint.color = palette.starMid
        canvas.drawPath(pathC, fillPaint)
        fillPaint.color = palette.starNear
        canvas.drawPath(pathD, fillPaint)
    }

    private fun drawWarp(
        canvas: Canvas,
        width: Float,
        height: Float,
        cx: Float,
        cy: Float,
        scaleX: Float,
        scaleY: Float,
        progress: Double,
        activeSpeed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        pathA.rewind()
        pathB.rewind()
        pathC.rewind()
        pathD.rewind()

        val trailDepth = 0.020 + activeSpeed * 0.020
        val count = min(density.starCount, StarSimulation.stars.size)
        for (i in 0 until count) {
            val star = StarSimulation.stars[i]
            val travel = (star.z0 + progress) % 1.0
            val rawZ = 1.0 - travel
            val z = max(0.006, rawZ)
            val tailZ = min(1.0, rawZ + trailDepth)

            val hx = floor(cx + star.x * scaleX / z).toFloat()
            val hy = floor(cy + star.y * scaleY / z).toFloat()
            val tx = floor(cx + star.x * scaleX / max(0.006, tailZ)).toFloat()
            val ty = floor(cy + star.y * scaleY / max(0.006, tailZ)).toFloat()

            if (max(hx, tx) < -8f || min(hx, tx) > width + 8f ||
                max(hy, ty) < -8f || min(hy, ty) > height + 8f
            ) continue

            val target = when {
                z > 0.88 -> pathA
                z > 0.68 -> pathB
                z > 0.36 -> pathC
                else -> pathD
            }
            target.moveTo(tx, ty)
            target.lineTo(hx, hy)
        }

        strokePaint.color = palette.starHorizon
        strokePaint.strokeWidth = 1.5f
        canvas.drawPath(pathA, strokePaint)

        strokePaint.color = palette.starFar
        strokePaint.strokeWidth = 2.2f
        canvas.drawPath(pathB, strokePaint)

        strokePaint.color = palette.starMid
        strokePaint.strokeWidth = 3.0f
        canvas.drawPath(pathC, strokePaint)

        strokePaint.color = palette.starNear
        strokePaint.strokeWidth = 4.2f
        canvas.drawPath(pathD, strokePaint)
    }

    private fun drawApples(
        canvas: Canvas,
        width: Float,
        height: Float,
        cx: Float,
        cy: Float,
        scaleX: Float,
        scaleY: Float,
        progress: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        val bitmap = appleBitmaps[palette] ?: return
        val items = StarSimulation.applesFor(density)
        val split = StarSimulation.depthSplitIndex(items, progress)
        val baseSize = min(width, height) * 0.028f

        fun drawRange(start: Int, end: Int) {
            for (i in start until end) {
                val star = items[i]
                val travel = (star.z0 + progress) % 1.0
                val z = max(0.06, 1.0 - travel)
                val p = (1.0 / z).toFloat()
                val px = cx + (star.x * scaleX * p).toFloat()
                val py = cy + (star.y * scaleY * p).toFloat()
                val aw = max(8f, baseSize * p)
                val ah = aw * 1.125f
                if (px + aw < 0f || px - aw > width || py + ah < 0f || py - ah > height) continue

                bitmapPaint.alpha = (StarSimulation.horizonAlpha(z) * 255f).roundToInt()
                dstRect.set(px - aw * 0.5f, py - ah * 0.5f, px + aw * 0.5f, py + ah * 0.5f)
                canvas.drawBitmap(bitmap, srcRect, dstRect, bitmapPaint)
            }
        }

        // Back-to-front painter's order
        drawRange(split, items.size)
        drawRange(0, split)
        bitmapPaint.alpha = 255
    }

    private fun drawMystify(
        canvas: Canvas,
        width: Float,
        height: Float,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        val tNow = elapsed * 3.1
        val step = 0.11
        val polyCount = min(density.mystifyPolygonCount, StarSimulation.mystifyPolygons.size)

        for (pIdx in 0 until polyCount) {
            val verts = StarSimulation.mystifyPolygons[pIdx]
            val colors = palette.mystifyTrails[pIdx % palette.mystifyTrails.size]

            pathA.rewind()
            pathB.rewind()
            pathC.rewind()

            for (echo in 6 downTo 0) {
                val target = when {
                    echo >= 4 -> pathA
                    echo >= 1 -> pathB
                    else -> pathC
                }
                val t = tNow - echo * step
                for (v in verts.indices) {
                    val pt = verts[v]
                    val vx = (StarSimulation.triangleBounce(pt.x0 + pt.vx * t) * width).toFloat()
                    val vy = (StarSimulation.triangleBounce(pt.y0 + pt.vy * t) * height).toFloat()
                    if (v == 0) target.moveTo(vx, vy) else target.lineTo(vx, vy)
                }
                target.close()
            }

            strokePaint.color = colors.tail
            strokePaint.strokeWidth = 1.5f
            canvas.drawPath(pathA, strokePaint)

            strokePaint.color = colors.mid
            strokePaint.strokeWidth = 2.2f
            canvas.drawPath(pathB, strokePaint)

            strokePaint.color = colors.lead
            strokePaint.strokeWidth = 3.2f
            canvas.drawPath(pathC, strokePaint)
        }
    }

    companion object {
        private val appleBitmaps: Map<DisplayPalette, Bitmap> by lazy {
            val mask = StarSimulation.appleMask
            val w = 16
            val h = mask.size
            DisplayPalette.entries.associateWith { palette ->
                val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
                val pixels = IntArray(w * h)
                for (row in 0 until h) {
                    val line = mask[row]
                    for (col in 0 until w) {
                        if (line[col] == '#') {
                            val q = (if (row < 9) 0 else 2) + (if (col < 8) 0 else 1)
                            pixels[row * w + col] = palette.appleQuadsArgb[q]
                        }
                    }
                }
                bmp.setPixels(pixels, 0, w, 0, 0, w, h)
                bmp
            }
        }
    }
}

@Composable
fun StarfieldCanvas(
    speed: StarSpeed,
    paused: Boolean,
    reduceMotion: Boolean,
    mode: ScreensaverMode,
    density: StarDensity,
    palette: DisplayPalette,
    scanlines: Boolean,
    clockFormat: ClockFormat = ClockFormat.OFF,
    modifier: Modifier = Modifier
) {
    val clock = remember { StarfieldClock() }
    val renderer = remember { StarfieldRenderer() }
    var elapsed by remember { mutableDoubleStateOf(0.42) }
    var activeSpeed by remember { mutableDoubleStateOf(speed.multiplier) }
    val clockText = if (clockFormat == ClockFormat.OFF) "" else clockFormat.formatted(System.currentTimeMillis())

    LaunchedEffect(paused, speed, reduceMotion) {
        if (paused) {
            val nowSec = System.nanoTime() / 1_000_000_000.0
            val tick = clock.advance(nowSec, speed.multiplier, reduceMotion, paused = true)
            elapsed = tick.elapsed
            activeSpeed = tick.activeSpeed
            return@LaunchedEffect
        }
        while (true) {
            withFrameNanos { frameNanos ->
                val tick = clock.advance(
                    timestampSec = frameNanos / 1_000_000_000.0,
                    targetSpeed = speed.multiplier,
                    reduceMotion = reduceMotion,
                    paused = false
                )
                elapsed = tick.elapsed
                activeSpeed = tick.activeSpeed
            }
        }
    }

    ComposeCanvas(modifier = modifier.fillMaxSize()) {
        renderer.draw(
            canvas = drawContext.canvas.nativeCanvas,
            width = size.width,
            height = size.height,
            elapsed = elapsed,
            activeSpeed = activeSpeed,
            mode = mode,
            density = density,
            palette = palette,
            scanlines = scanlines,
            clockText = clockText
        )
    }
}

@Composable
fun RetroClockOverlay(
    format: ClockFormat,
    palette: DisplayPalette,
    modifier: Modifier = Modifier
) {
    if (format == ClockFormat.OFF) return

    var nowMillis by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(format) {
        while (true) {
            nowMillis = System.currentTimeMillis()
            delay(15_000L)
        }
    }

    val placement = ClockFormat.oledSafePlacement(nowMillis)
    val alignment = when (placement.corner) {
        ClockCorner.BOTTOM_END -> Alignment.BottomEnd
        ClockCorner.BOTTOM_START -> Alignment.BottomStart
        ClockCorner.TOP_END -> Alignment.TopEnd
        ClockCorner.TOP_START -> Alignment.TopStart
    }

    Box(
        modifier = modifier
            .fillMaxSize()
            .padding(horizontal = 28.dp, vertical = 22.dp),
        contentAlignment = alignment
    ) {
        Text(
            text = format.formatted(nowMillis),
            fontFamily = FontFamily.Monospace,
            fontWeight = FontWeight.Bold,
            fontSize = 20.sp,
            color = ComposeColor(palette.primaryText),
            modifier = Modifier
                .offset { IntOffset(placement.offsetX.roundToInt(), placement.offsetY.roundToInt()) }
                .background(ComposeColor.Black.copy(alpha = 0.72f))
                .border(1.dp, ComposeColor(palette.borderInner))
                .padding(horizontal = 12.dp, vertical = 6.dp)
        )
    }
}

/** Standalone Choreographer-backed View used by StarfieldDreamService (system screensaver). */
class StarfieldDreamView(
    context: Context,
    private val settings: SettingsSnapshot
) : View(context), Choreographer.FrameCallback {
    private val renderer = StarfieldRenderer()
    private val clock = StarfieldClock(initialElapsed = 0.42)
    private val reduceMotion = isSystemReduceMotionEnabled(context)
    private var activeMode = settings.mode
    private var lastAutoCycleMs = System.currentTimeMillis()
    private var elapsed = 0.42
    private var activeSpeed = settings.speed.multiplier
    private var running = false

    private val densityScale = context.resources.displayMetrics.density
    private val clockBgPaint = Paint().apply {
        style = Paint.Style.FILL
        color = Color.argb(184, 0, 0, 0)
    }
    private val clockBorderPaint = Paint().apply {
        style = Paint.Style.STROKE
        strokeWidth = 1f * densityScale
        color = settings.palette.borderInner
    }
    private val clockTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = Typeface.MONOSPACE
        isFakeBoldText = true
        textSize = 20f * densityScale
        color = settings.palette.primaryText
    }
    private val clockRect = RectF()
    private var lastClockCheckMs = 0L
    private var cachedClockText = ""
    private var cachedClockPlacement = ClockPlacement(ClockCorner.BOTTOM_END, 0f, 0f)

    fun startAnimation() {
        if (!running) {
            running = true
            Choreographer.getInstance().postFrameCallback(this)
        }
    }

    fun stopAnimation() {
        running = false
        Choreographer.getInstance().removeFrameCallback(this)
    }

    override fun doFrame(frameTimeNanos: Long) {
        if (!running) return
        val tick = clock.advance(
            timestampSec = frameTimeNanos / 1_000_000_000.0,
            targetSpeed = settings.speed.multiplier,
            reduceMotion = reduceMotion,
            paused = false
        )
        elapsed = tick.elapsed
        activeSpeed = tick.activeSpeed

        val now = System.currentTimeMillis()
        settings.autoCycle.seconds?.let { intervalSec ->
            if (now - lastAutoCycleMs >= intervalSec * 1000L) {
                lastAutoCycleMs = now
                activeMode = activeMode.stepped(1, settings.pack)
            }
        }

        if (settings.clockFormat != ClockFormat.OFF && (lastClockCheckMs == 0L || now - lastClockCheckMs >= 15_000L)) {
            lastClockCheckMs = now
            cachedClockText = settings.clockFormat.formatted(now)
            cachedClockPlacement = ClockFormat.oledSafePlacement(now)
        }

        invalidate()
        Choreographer.getInstance().postFrameCallback(this)
    }

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        renderer.draw(
            canvas = canvas,
            width = w,
            height = h,
            elapsed = elapsed,
            activeSpeed = activeSpeed,
            mode = activeMode,
            density = settings.density,
            palette = settings.palette,
            scanlines = settings.scanlines,
            clockText = cachedClockText
        )

        if (settings.clockFormat != ClockFormat.OFF && cachedClockText.isNotEmpty()) {
            val padH = 12f * densityScale
            val padV = 6f * densityScale
            val edgeH = 28f * densityScale
            val edgeV = 22f * densityScale
            val textW = clockTextPaint.measureText(cachedClockText)
            val fm = clockTextPaint.fontMetrics
            val textH = fm.descent - fm.ascent
            val boxW = textW + padH * 2f
            val boxH = textH + padV * 2f

            val baseX = when (cachedClockPlacement.corner) {
                ClockCorner.TOP_START, ClockCorner.BOTTOM_START -> edgeH
                ClockCorner.TOP_END, ClockCorner.BOTTOM_END -> w - edgeH - boxW
            }
            val baseY = when (cachedClockPlacement.corner) {
                ClockCorner.TOP_START, ClockCorner.TOP_END -> edgeV
                ClockCorner.BOTTOM_START, ClockCorner.BOTTOM_END -> h - edgeV - boxH
            }
            val left = baseX + cachedClockPlacement.offsetX * densityScale
            val top = baseY + cachedClockPlacement.offsetY * densityScale
            clockRect.set(left, top, left + boxW, top + boxH)
            canvas.drawRect(clockRect, clockBgPaint)
            canvas.drawRect(clockRect, clockBorderPaint)
            canvas.drawText(cachedClockText, left + padH, top + padV - fm.ascent, clockTextPaint)
        }
    }
}

fun isSystemReduceMotionEnabled(context: Context): Boolean {
    return try {
        val scale = Settings.Global.getFloat(
            context.contentResolver,
            Settings.Global.ANIMATOR_DURATION_SCALE,
            1.0f
        )
        scale == 0f
    } catch (_: Throwable) {
        false
    }
}
