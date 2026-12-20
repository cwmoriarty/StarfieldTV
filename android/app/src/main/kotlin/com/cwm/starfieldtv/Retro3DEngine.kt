package com.cwm.starfieldtv

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

internal data class Vec3(val x: Double, val y: Double, val z: Double) {
    operator fun plus(b: Vec3) = Vec3(x + b.x, y + b.y, z + b.z)
    operator fun minus(b: Vec3) = Vec3(x - b.x, y - b.y, z - b.z)
    operator fun times(s: Double) = Vec3(x * s, y * s, z * s)
    fun dot(b: Vec3) = x * b.x + y * b.y + z * b.z
    fun cross(b: Vec3) = Vec3(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x)
    val length get() = sqrt(x * x + y * y + z * z)
    val normalized: Vec3 get() {
        val l = length
        return if (l > 1e-9) Vec3(x / l, y / l, z / l) else Vec3(0.0, 0.0, 1.0)
    }
    fun rotated(rx: Double, ry: Double, rz: Double): Vec3 {
        val cx = cos(rx); val sx = sin(rx)
        val y1 = y * cx - z * sx; val z1 = y * sx + z * cx
        val cy = cos(ry); val sy = sin(ry)
        val x2 = x * cy + z1 * sy; val z2 = -x * sy + z1 * cy
        val cz = cos(rz); val sz = sin(rz)
        return Vec3(x2 * cz - y1 * sz, x2 * sz + y1 * cz, z2)
    }
}

internal object RetroFont5x7 {
    val glyphs: Map<Char, IntArray> = mapOf(
        'A' to intArrayOf(0x0E,0x11,0x11,0x1F,0x11,0x11,0x11),
        'B' to intArrayOf(0x1E,0x11,0x11,0x1E,0x11,0x11,0x1E),
        'C' to intArrayOf(0x0E,0x11,0x10,0x10,0x10,0x11,0x0E),
        'D' to intArrayOf(0x1E,0x11,0x11,0x11,0x11,0x11,0x1E),
        'E' to intArrayOf(0x1F,0x10,0x10,0x1E,0x10,0x10,0x1F),
        'F' to intArrayOf(0x1F,0x10,0x10,0x1E,0x10,0x10,0x10),
        'G' to intArrayOf(0x0E,0x11,0x10,0x17,0x11,0x11,0x0E),
        'H' to intArrayOf(0x11,0x11,0x11,0x1F,0x11,0x11,0x11),
        'I' to intArrayOf(0x0E,0x04,0x04,0x04,0x04,0x04,0x0E),
        'J' to intArrayOf(0x07,0x02,0x02,0x02,0x12,0x12,0x0C),
        'K' to intArrayOf(0x11,0x12,0x14,0x18,0x14,0x12,0x11),
        'L' to intArrayOf(0x10,0x10,0x10,0x10,0x10,0x10,0x1F),
        'M' to intArrayOf(0x11,0x1B,0x15,0x11,0x11,0x11,0x11),
        'N' to intArrayOf(0x11,0x19,0x15,0x13,0x11,0x11,0x11),
        'O' to intArrayOf(0x0E,0x11,0x11,0x11,0x11,0x11,0x0E),
        'P' to intArrayOf(0x1E,0x11,0x11,0x1E,0x10,0x10,0x10),
        'Q' to intArrayOf(0x0E,0x11,0x11,0x11,0x15,0x12,0x0D),
        'R' to intArrayOf(0x1E,0x11,0x11,0x1E,0x14,0x12,0x11),
        'S' to intArrayOf(0x0F,0x10,0x10,0x0E,0x01,0x01,0x1E),
        'T' to intArrayOf(0x1F,0x04,0x04,0x04,0x04,0x04,0x04),
        'U' to intArrayOf(0x11,0x11,0x11,0x11,0x11,0x11,0x0E),
        'V' to intArrayOf(0x11,0x11,0x11,0x11,0x11,0x0A,0x04),
        'W' to intArrayOf(0x11,0x11,0x11,0x15,0x15,0x1B,0x11),
        'X' to intArrayOf(0x11,0x11,0x0A,0x04,0x0A,0x11,0x11),
        'Y' to intArrayOf(0x11,0x11,0x0A,0x04,0x04,0x04,0x04),
        'Z' to intArrayOf(0x1F,0x01,0x02,0x04,0x08,0x10,0x1F),
        '0' to intArrayOf(0x0E,0x11,0x13,0x15,0x19,0x11,0x0E),
        '1' to intArrayOf(0x04,0x0C,0x04,0x04,0x04,0x04,0x0E),
        '2' to intArrayOf(0x0E,0x11,0x01,0x06,0x08,0x10,0x1F),
        '3' to intArrayOf(0x1E,0x01,0x01,0x0E,0x01,0x01,0x1E),
        '4' to intArrayOf(0x02,0x06,0x0A,0x12,0x1F,0x02,0x02),
        '5' to intArrayOf(0x1F,0x10,0x1E,0x01,0x01,0x11,0x0E),
        '6' to intArrayOf(0x0E,0x10,0x10,0x1E,0x11,0x11,0x0E),
        '7' to intArrayOf(0x1F,0x01,0x02,0x04,0x08,0x08,0x08),
        '8' to intArrayOf(0x0E,0x11,0x11,0x0E,0x11,0x11,0x0E),
        '9' to intArrayOf(0x0E,0x11,0x11,0x0F,0x01,0x01,0x0E),
        ':' to intArrayOf(0x00,0x04,0x04,0x00,0x04,0x04,0x00),
        '.' to intArrayOf(0x00,0x00,0x00,0x00,0x00,0x0C,0x0C),
        '-' to intArrayOf(0x00,0x00,0x00,0x1F,0x00,0x00,0x00),
        ' ' to intArrayOf(0x00,0x00,0x00,0x00,0x00,0x00,0x00)
    )
}

internal fun scaleFactor(density: StarDensity): Double = when (density) {
    StarDensity.LOW -> 0.65
    StarDensity.NORMAL -> 1.0
    StarDensity.HIGH -> 1.35
}

internal fun withAlpha(color: Int, alpha: Double): Int {
    val a = (alpha.coerceIn(0.0, 1.0) * 255.0).toInt().coerceIn(0, 255)
    return (a shl 24) or (color and 0x00FFFFFF)
}

/** Pure-math software 3D renderer for all 5 Windows 95 OpenGL screensavers. */
internal object Retro3DEngine {
    private val keyLight = Vec3(-0.45, -0.62, -0.64).normalized
    private val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val path = Path()
    private val oval = RectF()

    private class LitFace(val xs: FloatArray, val ys: FloatArray, val depth: Double, val color: Int, val stroke: Int = 0)
    private data class PipeSeg(val a: Vec3, val b: Vec3, val colorIdx: Int, val isElbow: Boolean, val isTeapot: Boolean)
    private data class TourStep(val x: Double, val y: Double, val dx: Double, val dy: Double)

    private const val MAZE_SIZE = 11
    private val mazeGrid: Array<BooleanArray> = buildMaze()
    private val mazeTour: List<TourStep> = buildTour()
    private val pipeSegments: List<PipeSeg> = buildPipes()

    private fun buildMaze(): Array<BooleanArray> {
        val g = Array(MAZE_SIZE) { BooleanArray(MAZE_SIZE) { true } }
        val rng = RetroRng(0x1995_3D4A_2E17L)
        fun carve(x: Int, y: Int) {
            g[y][x] = false
            val dirs = mutableListOf(2 to 0, -2 to 0, 0 to 2, 0 to -2)
            for (i in dirs.size - 1 downTo 1) {
                val j = rng.nextInt(i + 1)
                val tmp = dirs[i]; dirs[i] = dirs[j]; dirs[j] = tmp
            }
            for ((dx, dy) in dirs) {
                val nx = x + dx; val ny = y + dy
                if (nx > 0 && ny > 0 && nx < MAZE_SIZE - 1 && ny < MAZE_SIZE - 1 && g[ny][nx]) {
                    g[y + dy / 2][x + dx / 2] = false
                    carve(nx, ny)
                }
            }
        }
        carve(1, 1)
        g[3][4] = false; g[7][6] = false; g[5][2] = false
        return g
    }

    private fun buildTour(): List<TourStep> {
        val dirs = arrayOf(1 to 0, 0 to 1, -1 to 0, 0 to -1)
        var x = 1; var y = 1; var d = 0
        val out = ArrayList<TourStep>(240)
        repeat(240) {
            out.add(TourStep(x + 0.5, y + 0.5, dirs[d].first.toDouble(), dirs[d].second.toDouble()))
            val candidates = intArrayOf((d + 1) % 4, d, (d + 3) % 4, (d + 2) % 4)
            var chosen = (d + 2) % 4
            for (c in candidates) {
                val nx = x + dirs[c].first; val ny = y + dirs[c].second
                if (nx in 0 until MAZE_SIZE && ny in 0 until MAZE_SIZE && !mazeGrid[ny][nx]) {
                    chosen = c; break
                }
            }
            d = chosen
            x += dirs[d].first; y += dirs[d].second
        }
        return out
    }

    private fun buildPipes(): List<PipeSeg> {
        val rng = RetroRng(0x3D91_9E57_1995L)
        val gx = 9; val gy = 7; val gz = 9
        val occ = HashSet<Int>()
        fun key(x: Int, y: Int, z: Int) = (z * gy + y) * gx + x
        fun world(x: Int, y: Int, z: Int) = Vec3((x - 4.0) * 0.9, (y - 3.0) * 0.9, (z - 4.0) * 0.9)
        val dirs = arrayOf(
            Triple(1,0,0), Triple(-1,0,0), Triple(0,1,0),
            Triple(0,-1,0), Triple(0,0,1), Triple(0,0,-1)
        )
        val segs = ArrayList<PipeSeg>()
        var teapots = 0
        for (run in 0 until 8) {
            var cx = rng.nextInt(gx); var cy = rng.nextInt(gy); var cz = rng.nextInt(gz)
            var tries = 0
            while (occ.contains(key(cx, cy, cz)) && tries < 40) {
                cx = rng.nextInt(gx); cy = rng.nextInt(gy); cz = rng.nextInt(gz); tries++
            }
            if (occ.contains(key(cx, cy, cz))) continue
            occ.add(key(cx, cy, cz))
            var dir = rng.nextInt(6)
            for (step in 0 until 32) {
                val wantStraight = rng.nextUnit() < 0.62
                val opts = ArrayList<Int>(6)
                if (wantStraight) opts.add(dir)
                for (c in 0 until 6) if (c != dir && c != (dir xor 1)) opts.add(c)
                if (!wantStraight) opts.add(dir)
                if (opts.size > 2) {
                    for (i in opts.size - 1 downTo 2) {
                        val j = 1 + rng.nextInt(i)
                        val tmp = opts[i]; opts[i] = opts[j]; opts[j] = tmp
                    }
                }
                var moved = false
                for (c in opts) {
                    val (dx, dy, dz) = dirs[c]
                    val nx = cx + dx; val ny = cy + dy; val nz = cz + dz
                    if (nx in 0 until gx && ny in 0 until gy && nz in 0 until gz && !occ.contains(key(nx, ny, nz))) {
                        val isElbow = step > 0 && c != dir
                        val isTeapot = isElbow && teapots < 4 && rng.nextUnit() < 0.14
                        if (isTeapot) teapots++
                        segs.add(PipeSeg(world(cx, cy, cz), world(nx, ny, nz), run % 6, isElbow, isTeapot))
                        occ.add(key(nx, ny, nz))
                        cx = nx; cy = ny; cz = nz; dir = c; moved = true
                        break
                    }
                }
                if (!moved) break
            }
        }
        return segs
    }

    private fun project(v: Vec3, cx: Float, cy: Float, focal: Float, camZ: Double): Triple<Float, Float, Double>? {
        val z = v.z + camZ
        if (z <= 0.2) return null
        val s = focal / z
        return Triple((cx + v.x * s).toFloat(), (cy + v.y * s).toFloat(), z)
    }

    private fun drawFaces(canvas: Canvas, faces: MutableList<LitFace>) {
        faces.sortByDescending { it.depth }
        for (f in faces) {
            path.reset()
            path.moveTo(f.xs[0], f.ys[0])
            for (i in 1 until f.xs.size) path.lineTo(f.xs[i], f.ys[i])
            path.close()
            fillPaint.color = f.color
            canvas.drawPath(path, fillPaint)
            if (f.stroke != 0) {
                strokePaint.color = f.stroke
                strokePaint.strokeWidth = 1.5f
                canvas.drawPath(path, strokePaint)
            }
        }
    }

    fun drawPipes(canvas: Canvas, w: Float, h: Float, elapsed: Double, density: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f
        val focal = min(w, h) * 0.92f
        val camZ = 8.4
        val yaw = elapsed * 2.1
        val pitch = 0.28 + sin(elapsed * 0.9) * 0.18
        val cycle = max(20, (pipeSegments.size * min(1.0, 0.55 + scaleFactor(density) * 0.35)).toInt())
        val cursor = ((elapsed * 32.0) % (cycle + 14.0) + (cycle + 14.0)) % (cycle + 14.0)
        val count = min(cycle, max(1, cursor.toInt()))
        val fade = if (cursor > cycle + 4) max(0.0, 1.0 - (cursor - (cycle + 4)) / 10.0) else 1.0

        data class DrawPipe(val x1: Float, val y1: Float, val x2: Float, val y2: Float, val depth: Double, val r: Float, val c: Int, val elbow: Boolean, val teapot: Boolean)
        val items = ArrayList<DrawPipe>(count)
        for (i in 0 until count) {
            val s = pipeSegments[i]
            val pa = project(s.a.rotated(pitch, yaw, 0.0), cx, cy, focal, camZ) ?: continue
            val pb = project(s.b.rotated(pitch, yaw, 0.0), cx, cy, focal, camZ) ?: continue
            val midZ = (pa.third + pb.third) * 0.5
            val r = max(3.5f, (focal * (0.16 / midZ)).toFloat())
            items.add(DrawPipe(pa.first, pa.second, pb.first, pb.second, midZ, r, s.colorIdx, s.isElbow, s.isTeapot))
        }
        items.sortByDescending { it.depth }

        for (it in items) {
            val shade = (1.45 - it.depth * 0.085).coerceIn(0.28, 1.0)
            val mid = pal.shaded(it.c, shade * 0.88, fade)
            val spec = pal.shaded(it.c, min(1.15, shade * 1.20), fade)

            strokePaint.color = mid; strokePaint.strokeWidth = it.r * 1.75f
            canvas.drawLine(it.x1, it.y1, it.x2, it.y2, strokePaint)

            val dx = it.x2 - it.x1; val dy = it.y2 - it.y1
            val len = max(1f, hypot(dx, dy))
            val nx = -dy / len * it.r * 0.34f; val ny = dx / len * it.r * 0.34f
            strokePaint.color = spec; strokePaint.strokeWidth = max(1.2f, it.r * 0.42f)
            canvas.drawLine(it.x1 + nx, it.y1 + ny, it.x2 + nx, it.y2 + ny, strokePaint)

            if (it.teapot) {
                val r = it.r * 1.65f
                oval.set(it.x1 - r, it.y1 - r * 0.78f, it.x1 + r, it.y1 + r * 0.78f)
                fillPaint.color = mid; canvas.drawOval(oval, fillPaint)
                strokePaint.color = withAlpha(spec, 0.6); strokePaint.strokeWidth = 1.2f; canvas.drawOval(oval, strokePaint)
                strokePaint.color = spec; strokePaint.strokeWidth = max(2f, r * 0.36f)
                canvas.drawLine(it.x1 + r * 0.85f, it.y1, it.x1 + r * 1.55f, it.y1 - r * 0.45f, strokePaint)
                oval.set(it.x1 - r * 1.48f, it.y1 - r * 0.48f, it.x1 - r * 0.76f, it.y1 + r * 0.48f)
                strokePaint.color = mid; strokePaint.strokeWidth = max(1.5f, r * 0.24f); canvas.drawOval(oval, strokePaint)
                oval.set(it.x1 - r * 0.24f, it.y1 - r * 1.08f, it.x1 + r * 0.24f, it.y1 - r * 0.66f)
                fillPaint.color = spec; canvas.drawOval(oval, fillPaint)
            } else if (it.elbow) {
                val r = it.r * 1.32f
                fillPaint.color = mid; canvas.drawCircle(it.x1, it.y1, r, fillPaint)
                fillPaint.color = spec; canvas.drawCircle(it.x1 - r * 0.14f, it.y1 - r * 0.14f, r * 0.28f, fillPaint)
            }
        }
    }

    fun drawMaze(canvas: Canvas, w: Float, h: Float, elapsed: Double, density: StarDensity, pal: DisplayPalette) {
        val halfH = h * 0.5f
        fillPaint.color = pal.shaded(5, 0.16); canvas.drawRect(0f, 0f, w, halfH, fillPaint)
        fillPaint.color = pal.shaded(5, 0.08); canvas.drawRect(0f, halfH * 0.72f, w, halfH, fillPaint)
        fillPaint.color = pal.shaded(0, 0.14); canvas.drawRect(0f, halfH, w, h, fillPaint)
        fillPaint.color = pal.shaded(0, 0.06); canvas.drawRect(0f, halfH, w, halfH * 1.28f, fillPaint)

        val stepPos = ((elapsed * 14.0) % mazeTour.size + mazeTour.size) % mazeTour.size
        val idx = stepPos.toInt()
        val frac = stepPos - idx
        val p0 = mazeTour[idx]; val p1 = mazeTour[(idx + 1) % mazeTour.size]
        val camX = p0.x + (p1.x - p0.x) * frac
        val camY = p0.y + (p1.y - p0.y) * frac
        val a0 = atan2(p0.dy, p0.dx); val a1 = atan2(p1.dy, p1.dx)
        var da = a1 - a0
        while (da > PI) da -= 2.0 * PI
        while (da < -PI) da += 2.0 * PI
        val ang = a0 + da * frac
        val dirX = cos(ang); val dirY = sin(ang)
        val planeX = -dirY * 0.66; val planeY = dirX * 0.66

        val cols = when (density) { StarDensity.LOW -> 96; StarDensity.NORMAL -> 144; StarDensity.HIGH -> 192 }
        val colW = w / cols
        path.reset()

        for (col in 0 until cols) {
            val cameraX = 2.0 * col / cols - 1.0
            val rayX = dirX + planeX * cameraX; val rayY = dirY + planeY * cameraX
            var mapX = floor(camX).toInt(); var mapY = floor(camY).toInt()
            val ddx = if (abs(rayX) < 1e-9) 1e30 else abs(1.0 / rayX)
            val ddy = if (abs(rayY) < 1e-9) 1e30 else abs(1.0 / rayY)
            var stepX: Int; var sdx: Double
            var stepY: Int; var sdy: Double
            if (rayX < 0) { stepX = -1; sdx = (camX - mapX) * ddx } else { stepX = 1; sdx = (mapX + 1.0 - camX) * ddx }
            if (rayY < 0) { stepY = -1; sdy = (camY - mapY) * ddy } else { stepY = 1; sdy = (mapY + 1.0 - camY) * ddy }
            var hit = false; var side = 0; var steps = 0
            while (!hit && steps < 24) {
                steps++
                if (sdx < sdy) { sdx += ddx; mapX += stepX; side = 0 } else { sdy += ddy; mapY += stepY; side = 1 }
                if (mapX !in 0 until MAZE_SIZE || mapY !in 0 until MAZE_SIZE || mazeGrid[mapY][mapX]) hit = true
            }
            val dist = max(0.08, if (side == 0) sdx - ddx else sdy - ddy)
            val lineH = min(h * 1.4f, (h / dist).toFloat())
            val y0 = halfH - lineH * 0.5f; val x0 = col * colW
            val wallX = if (side == 0) camY + dist * rayY else camX + dist * rayX
            val tx = wallX - floor(wallX)
            val isEdge = tx < 0.022 || tx > 0.978
            val shade = (1.15 - dist * 0.14).coerceIn(0.14, 1.0) * if (side == 1) 0.72 else 1.0
            fillPaint.color = if (pal == DisplayPalette.EGA) {
                Color.rgb((194 * shade).toInt().coerceIn(0,255), (72 * shade).toInt().coerceIn(0,255), (46 * shade).toInt().coerceIn(0,255))
            } else {
                pal.shaded(if (side == 1) 1 else 0, shade)
            }
            canvas.drawRect(x0, y0, x0 + colW + 0.8f, y0 + lineH, fillPaint)
            if (dist < 6.0) {
                for (r in 0..3) {
                    val ry = y0 + lineH * (r * 0.25f)
                    if (r > 0) path.addRect(x0, ry, x0 + colW + 0.6f, ry + max(1f, lineH * 0.024f), Path.Direction.CW)
                    val off = if (r % 2 == 0) 0.0 else 0.25
                    val b = (tx + off) % 0.5
                    if (b < 0.022 || isEdge) path.addRect(x0, ry, x0 + colW + 0.5f, ry + lineH * 0.25f, Path.Direction.CW)
                }
            }
        }
        fillPaint.color = Color.argb(115, 0, 0, 0)
        canvas.drawPath(path, fillPaint)

        // Floating rotating polyhedron
        val polyR = min(w, h) * 0.065f * (0.7 + 0.3 * sin(elapsed * 5.0)).toFloat()
        val px = w * 0.5f + sin(elapsed * 4.0).toFloat() * w * 0.04f
        val py = h * 0.46f + cos(elapsed * 9.0).toFloat() * h * 0.03f
        path.reset()
        for (k in 0 until 6) {
            val a = elapsed * 14.0 + k * (PI / 3.0)
            val vx = px + cos(a).toFloat() * polyR
            val vy = py + sin(a).toFloat() * polyR * 0.85f
            if (k == 0) path.moveTo(vx, vy) else path.lineTo(vx, vy)
        }
        path.close()
        fillPaint.color = withAlpha(pal.accent, 0.72); canvas.drawPath(path, fillPaint)
        strokePaint.color = pal.primaryText; strokePaint.strokeWidth = 2f; canvas.drawPath(path, strokePaint)
    }

    fun drawFlowerBox(canvas: Canvas, w: Float, h: Float, elapsed: Double, density: StarDensity, pal: DisplayPalette) {
        val pad = min(w, h) * 0.22f
        val cx = (pad + StarSimulation.triangleBounce(elapsed * 1.4) * max(1f, w - pad * 2)).toFloat()
        val cy = (pad + StarSimulation.triangleBounce(elapsed * 1.05 + 0.37) * max(1f, h - pad * 2)).toFloat()
        val focal = min(w, h) * 0.72f
        val rx = elapsed * 6.5; val ry = elapsed * 8.2; val rz = elapsed * 3.1
        val morph = 0.5 + 0.5 * sin(elapsed * 4.4)
        val n = when (density) { StarDensity.LOW -> 6; StarDensity.NORMAL -> 8; StarDensity.HIGH -> 10 }
        val shapeMode = sin(elapsed * 2.2)

        fun morphPt(u: Double, v: Double): Vec3 {
            val base = Vec3(u, v, 1.0)
            val r = max(0.01, base.length)
            val spike = 1.0 + morph * (0.65 * cos(u * PI) * cos(v * PI) - 0.15)
            val f = if (shapeMode > 0) (1.0 / r) * (0.78 + spike * 0.42) else (0.72 + (1.0 / r) * 0.35 + (spike - 1.0) * 0.55)
            return base * f
        }

        val axes = arrayOf(
            Triple(Vec3(1.0,0.0,0.0), Vec3(0.0,1.0,0.0), Vec3(0.0,0.0,1.0)),
            Triple(Vec3(-1.0,0.0,0.0), Vec3(0.0,1.0,0.0), Vec3(0.0,0.0,-1.0)),
            Triple(Vec3(0.0,0.0,-1.0), Vec3(0.0,1.0,0.0), Vec3(1.0,0.0,0.0)),
            Triple(Vec3(0.0,0.0,1.0), Vec3(0.0,1.0,0.0), Vec3(-1.0,0.0,0.0)),
            Triple(Vec3(1.0,0.0,0.0), Vec3(0.0,0.0,-1.0), Vec3(0.0,1.0,0.0)),
            Triple(Vec3(1.0,0.0,0.0), Vec3(0.0,0.0,1.0), Vec3(0.0,-1.0,0.0))
        )
        val faces = ArrayList<LitFace>(6 * n * n)
        for ((cIdx, ax) in axes.withIndex()) {
            val (au, av, an) = ax
            for (i in 0 until n) {
                val u0 = -1.0 + 2.0 * i / n; val u1 = -1.0 + 2.0 * (i + 1) / n
                for (j in 0 until n) {
                    val v0 = -1.0 + 2.0 * j / n; val v1 = -1.0 + 2.0 * (j + 1) / n
                    fun map(u: Double, v: Double): Vec3 {
                        val m = morphPt(u, v)
                        return (au * m.x + av * m.y + an * m.z).rotated(rx, ry, rz)
                    }
                    val p0 = map(u0, v0); val p1 = map(u1, v0); val p2 = map(u1, v1); val p3 = map(u0, v1)
                    val norm = (p1 - p0).cross(p3 - p0).normalized
                    if (norm.z > 0.15) continue
                    val s0 = project(p0, cx, cy, focal, 5.2) ?: continue
                    val s1 = project(p1, cx, cy, focal, 5.2) ?: continue
                    val s2 = project(p2, cx, cy, focal, 5.2) ?: continue
                    val s3 = project(p3, cx, cy, focal, 5.2) ?: continue
                    val light = max(0.22, abs(norm.dot(keyLight)))
                    faces.add(LitFace(
                        floatArrayOf(s0.first, s1.first, s2.first, s3.first),
                        floatArrayOf(s0.second, s1.second, s2.second, s3.second),
                        (s0.third + s1.third + s2.third + s3.third) * 0.25,
                        pal.shaded(cIdx, light * 1.1)
                    ))
                }
            }
        }
        drawFaces(canvas, faces)
    }

    fun drawFlyingObjects(canvas: Canvas, w: Float, h: Float, elapsed: Double, density: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f
        val focal = min(w, h) * 0.78f
        val objCount = when (density) { StarDensity.LOW -> 2; StarDensity.NORMAL -> 3; StarDensity.HIGH -> 4 }
        val faces = ArrayList<LitFace>()

        if (objCount >= 1) {
            val off = Vec3(sin(elapsed * 3.1) * 2.1, cos(elapsed * 2.4) * 1.1, sin(elapsed * 2.0) * 1.2)
            for (r in 0 until 5) for (c in 0 until 7) {
                fun pt(i: Int, j: Int): Vec3 {
                    val u = (i / 7.0 - 0.5) * 2.2; val v = (j / 5.0 - 0.5) * 1.5
                    val wv = sin(u * 2.6 + elapsed * 18.0) * 0.28 + cos(v * 2.0 + elapsed * 10.0) * 0.1
                    return Vec3(u, v, wv).rotated(0.3 + sin(elapsed * 3.0) * 0.3, elapsed * 4.5, 0.2) + off
                }
                val p0 = pt(c, r); val p1 = pt(c+1, r); val p2 = pt(c+1, r+1); val p3 = pt(c, r+1)
                val light = max(0.28, abs((p1 - p0).cross(p3 - p0).normalized.dot(keyLight)))
                val s0 = project(p0, cx, cy, focal, 6.5) ?: continue
                val s1 = project(p1, cx, cy, focal, 6.5) ?: continue
                val s2 = project(p2, cx, cy, focal, 6.5) ?: continue
                val s3 = project(p3, cx, cy, focal, 6.5) ?: continue
                faces.add(LitFace(floatArrayOf(s0.first,s1.first,s2.first,s3.first), floatArrayOf(s0.second,s1.second,s2.second,s3.second), (s0.third+s1.third+s2.third+s3.third)*0.25, pal.shaded((if (r<2) 0 else 2) + (if (c<3) 0 else 1), light * 1.15)))
            }
        }
        if (objCount >= 2) {
            val off = Vec3(cos(elapsed * 2.6 + 1.8) * 2.4, sin(elapsed * 3.3 + 0.9) * 1.3, cos(elapsed * 1.8) * 1.5)
            for (i in 0 until 16) for (j in 0 until 8) {
                val u0 = i / 16.0 * 2 * PI; val u1 = (i+1) / 16.0 * 2 * PI
                val v0 = j / 8.0 * 2 * PI; val v1 = (j+1) / 8.0 * 2 * PI
                fun pt(u: Double, v: Double) = Vec3((0.78 + 0.26*cos(v))*cos(u), (0.78 + 0.26*cos(v))*sin(u), 0.26*sin(v)).rotated(elapsed*7.2, elapsed*5.1, elapsed*2.2) + off
                val p0 = pt(u0,v0); val p1 = pt(u1,v0); val p2 = pt(u1,v1); val p3 = pt(u0,v1)
                val light = max(0.24, abs((p1 - p0).cross(p3 - p0).normalized.dot(keyLight)))
                val s0 = project(p0, cx, cy, focal, 6.5) ?: continue
                val s1 = project(p1, cx, cy, focal, 6.5) ?: continue
                val s2 = project(p2, cx, cy, focal, 6.5) ?: continue
                val s3 = project(p3, cx, cy, focal, 6.5) ?: continue
                faces.add(LitFace(floatArrayOf(s0.first,s1.first,s2.first,s3.first), floatArrayOf(s0.second,s1.second,s2.second,s3.second), (s0.third+s1.third+s2.third+s3.third)*0.25, pal.shaded(if ((i+j)%2==0) 4 else 3, light * 1.1)))
            }
        }
        if (objCount >= 3) {
            val off = Vec3(sin(elapsed * 2.1 + 3.4) * 2.2, sin(elapsed * 2.9 + 2.5) * 1.4, sin(elapsed * 1.5 + 1.0) * 1.1)
            val verts = arrayOf(
                Vec3(0.0,0.9,0.0), Vec3(0.0,-0.9,0.0), Vec3(0.72,0.0,0.0),
                Vec3(-0.72,0.0,0.0), Vec3(0.0,0.0,0.72), Vec3(0.0,0.0,-0.72)
            ).map { it.rotated(elapsed * 8.4, -elapsed * 6.0, elapsed * 3.1) + off }
            val tris = arrayOf(Triple(0,2,4), Triple(0,4,3), Triple(0,3,5), Triple(0,5,2), Triple(1,4,2), Triple(1,3,4), Triple(1,5,3), Triple(1,2,5))
            for ((idx, tr) in tris.withIndex()) {
                val (a, b, c) = tr
                val light = max(0.28, abs((verts[b]-verts[a]).cross(verts[c]-verts[a]).normalized.dot(keyLight)))
                val s0 = project(verts[a], cx, cy, focal, 6.5) ?: continue
                val s1 = project(verts[b], cx, cy, focal, 6.5) ?: continue
                val s2 = project(verts[c], cx, cy, focal, 6.5) ?: continue
                faces.add(LitFace(floatArrayOf(s0.first,s1.first,s2.first), floatArrayOf(s0.second,s1.second,s2.second), (s0.third+s1.third+s2.third)/3.0, pal.shaded(idx%6, light*1.12), withAlpha(pal.primaryText, 0.25)))
            }
        }
        if (objCount >= 4) {
            val off = Vec3(cos(elapsed * 2.0 + 4.2) * 2.5, -cos(elapsed * 2.2) * 1.4, cos(elapsed * 2.7) * 1.2)
            for (i in 0 until 16) {
                val t0 = (i / 16.0 - 0.5) * 2.8; val t1 = ((i+1) / 16.0 - 0.5) * 2.8
                fun rpt(t: Double, side: Double): Vec3 {
                    val a = t * 2.2 + elapsed * 10.0
                    return Vec3(t * 0.72, sin(a)*0.36 + side*0.28*cos(a), cos(a)*0.36 + side*0.28*sin(a)).rotated(elapsed*3.8, elapsed*5.2, 0.4) + off
                }
                val p0 = rpt(t0,-1.0); val p1 = rpt(t1,-1.0); val p2 = rpt(t1,1.0); val p3 = rpt(t0,1.0)
                val light = max(0.25, abs((p1 - p0).cross(p3 - p0).normalized.dot(keyLight)))
                val s0 = project(p0, cx, cy, focal, 6.5) ?: continue
                val s1 = project(p1, cx, cy, focal, 6.5) ?: continue
                val s2 = project(p2, cx, cy, focal, 6.5) ?: continue
                val s3 = project(p3, cx, cy, focal, 6.5) ?: continue
                faces.add(LitFace(floatArrayOf(s0.first,s1.first,s2.first,s3.first), floatArrayOf(s0.second,s1.second,s2.second,s3.second), (s0.third+s1.third+s2.third+s3.third)*0.25, pal.shaded(if (i%2==0) 0 else 2, light*1.15)))
            }
        }
        drawFaces(canvas, faces)
    }

    fun drawText3D(canvas: Canvas, w: Float, h: Float, elapsed: Double, text: String, pal: DisplayPalette) {
        val label = text.uppercase()
        val cx = w * 0.5f; val cy = h * 0.5f
        val focal = min(w, h) * 1.08f
        val ry = sin(elapsed * 5.2) * 0.56
        val rx = sin(elapsed * 3.8) * 0.26
        val rz = cos(elapsed * 2.9) * 0.08
        val charW = 6.0
        val totalCols = max(1, label.length) * charW - 1.0
        val unit = 6.2 / max(totalCols, 18.0)
        val depthHalf = unit * 1.15
        val half = unit * 0.48
        val faces = ArrayList<LitFace>()
        val quads = arrayOf(
            intArrayOf(0,1,2,3,0), intArrayOf(5,4,7,6,0), intArrayOf(4,0,3,7,1),
            intArrayOf(1,5,6,2,1), intArrayOf(4,5,1,0,2), intArrayOf(3,2,6,7,2)
        )
        for ((cIdx, ch) in label.withIndex()) {
            val rows = RetroFont5x7.glyphs[ch] ?: continue
            for ((rIdx, bits) in rows.withIndex()) {
                for (bit in 0 until 5) {
                    if (((bits ushr (4 - bit)) and 1) != 1) continue
                    val gx = (cIdx * charW + bit - totalCols * 0.5) * unit
                    val gy = (rIdx - 3.0) * unit
                    val box = arrayOf(
                        Vec3(gx-half, gy-half, -depthHalf), Vec3(gx+half, gy-half, -depthHalf),
                        Vec3(gx+half, gy+half, -depthHalf), Vec3(gx-half, gy+half, -depthHalf),
                        Vec3(gx-half, gy-half, depthHalf), Vec3(gx+half, gy-half, depthHalf),
                        Vec3(gx+half, gy+half, depthHalf), Vec3(gx-half, gy+half, depthHalf)
                    ).map { it.rotated(rx, ry, rz) }
                    for (q in quads) {
                        val norm = (box[q[1]] - box[q[0]]).cross(box[q[3]] - box[q[0]]).normalized
                        if (norm.z > 0.12) continue
                        val s0 = project(box[q[0]], cx, cy, focal, 7.4) ?: continue
                        val s1 = project(box[q[1]], cx, cy, focal, 7.4) ?: continue
                        val s2 = project(box[q[2]], cx, cy, focal, 7.4) ?: continue
                        val s3 = project(box[q[3]], cx, cy, focal, 7.4) ?: continue
                        val light = max(0.24, abs(norm.dot(keyLight)))
                        val colIdx = if (q[4] == 0) cIdx % 6 else 3
                        val boost = if (q[4] == 0) 1.15 else 0.72
                        faces.add(LitFace(floatArrayOf(s0.first,s1.first,s2.first,s3.first), floatArrayOf(s0.second,s1.second,s2.second,s3.second), (s0.third+s1.third+s2.third+s3.third)*0.25, pal.shaded(colIdx, light * boost)))
                    }
                }
            }
        }
        drawFaces(canvas, faces)
    }
}
