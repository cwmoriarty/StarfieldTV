package com.cwm.starfieldtv

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/** 1991–1998 Classic Screensavers — Group B (25 modes). */
internal object RetroClassicsB {
    private val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val path = Path()
    private val path2 = Path()

    fun draw(mode: ScreensaverMode, c: Canvas, w: Float, h: Float, elapsed: Double, d: StarDensity, pal: DisplayPalette) {
        when (mode) {
            ScreensaverMode.METABALLS -> drawMetaballs(c, w, h, elapsed, d, pal)
            ScreensaverMode.JULIA -> drawJulia(c, w, h, elapsed, d, pal)
            ScreensaverMode.MANDELBROT -> drawMandelbrot(c, w, h, elapsed, d, pal)
            ScreensaverMode.SIERPINSKI -> drawSierpinski(c, w, h, elapsed, d, pal)
            ScreensaverMode.DRAGON_CURVE -> drawDragonCurve(c, w, h, elapsed, d, pal)
            ScreensaverMode.FRACTAL_TREE -> drawFractalTree(c, w, h, elapsed, d, pal)
            ScreensaverMode.KOCH_SNOWFLAKE -> drawKochSnowflake(c, w, h, elapsed, d, pal)
            ScreensaverMode.HOPALONG -> drawHopalong(c, w, h, elapsed, d, pal)
            ScreensaverMode.LORENZ -> drawLorenz(c, w, h, elapsed, d, pal)
            ScreensaverMode.ROSSLER -> drawRossler(c, w, h, elapsed, d, pal)
            ScreensaverMode.HARMONOGRAPH -> drawHarmonograph(c, w, h, elapsed, d, pal)
            ScreensaverMode.PENDULUM_WAVE -> drawPendulumWave(c, w, h, elapsed, d, pal)
            ScreensaverMode.ORBITS -> drawOrbits(c, w, h, elapsed, d, pal)
            ScreensaverMode.HELIX -> drawHelix(c, w, h, elapsed, d, pal)
            ScreensaverMode.CUBE_FIELD -> drawCubeField(c, w, h, elapsed, d, pal)
            ScreensaverMode.CITY_SKYLINE -> drawCitySkyline(c, w, h, elapsed, d, pal)
            ScreensaverMode.RAINDROPS_GLASS -> drawRaindropsGlass(c, w, h, elapsed, d, pal)
            ScreensaverMode.BOUNCE_BALL -> drawBounceBall(c, w, h, elapsed, d, pal)
            ScreensaverMode.BREAKOUT -> drawBreakout(c, w, h, elapsed, d, pal)
            ScreensaverMode.PONG -> drawPong(c, w, h, elapsed, pal)
            ScreensaverMode.SNAKE -> drawSnake(c, w, h, elapsed, d, pal)
            ScreensaverMode.LANGTONS_ANT -> drawLangtonsAnt(c, w, h, elapsed, d, pal)
            ScreensaverMode.CIRCUIT -> drawCircuit(c, w, h, elapsed, d, pal)
            ScreensaverMode.SONAR -> drawSonar(c, w, h, elapsed, d, pal)
            ScreensaverMode.TV_STATIC -> drawTVStatic(c, w, h, elapsed, d, pal)
            else -> Unit
        }
    }

    private fun drawMetaballs(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = when (d) { StarDensity.LOW -> 30; StarDensity.NORMAL -> 42; StarDensity.HIGH -> 54 }
        val rows = when (d) { StarDensity.LOW -> 18; StarDensity.NORMAL -> 24; StarDensity.HIGH -> 32 }
        val bx = DoubleArray(5) { i -> 0.5 + 0.34 * cos(t * (3.0 + i * 0.7) + i * 1.4) }
        val by = DoubleArray(5) { i -> 0.5 + 0.34 * sin(t * (2.6 + i * 0.6) + i * 2.1) }
        val br = DoubleArray(5) { i -> 0.018 + (i % 2) * 0.009 }
        val cw = w / cols + 0.6f; val ch = h / rows + 0.6f
        for (y in 0 until rows) {
            val ny = y.toDouble() / rows
            for (x in 0 until cols) {
                val nx = x.toDouble() / cols
                var sum = 0.0
                for (i in 0 until 5) {
                    val dx = (nx - bx[i]) * 1.4; val dy = ny - by[i]
                    sum += br[i] / max(0.004, dx * dx + dy * dy)
                }
                if (sum > 0.78) {
                    fillPaint.color = pal.ramp(0.25 + min(1.0, (sum - 0.78) * 0.9) * 0.75)
                    c.drawRect(x * w / cols, y * h / rows, x * w / cols + cw, y * h / rows + ch, fillPaint)
                }
            }
        }
    }

    private fun drawJulia(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = when (d) { StarDensity.LOW -> 36; StarDensity.NORMAL -> 50; StarDensity.HIGH -> 64 }
        val rows = when (d) { StarDensity.LOW -> 20; StarDensity.NORMAL -> 28; StarDensity.HIGH -> 36 }
        val cr = 0.7885 * cos(t * 2.5); val ci = 0.7885 * sin(t * 2.5)
        val cw = w / cols + 0.6f; val ch = h / rows + 0.6f; val maxIt = 18
        for (y in 0 until rows) {
            val y0 = (y.toDouble() / rows - 0.5) * 2.4
            for (x in 0 until cols) {
                var zx = (x.toDouble() / cols - 0.5) * 3.4; var zy = y0; var it = 0
                while (zx * zx + zy * zy < 4.0 && it < maxIt) {
                    val tmp = zx * zx - zy * zy + cr; zy = 2.0 * zx * zy + ci; zx = tmp; it++
                }
                if (it < maxIt) {
                    fillPaint.color = pal.ramp(it.toDouble() / maxIt)
                    c.drawRect(x * w / cols, y * h / rows, x * w / cols + cw, y * h / rows + ch, fillPaint)
                }
            }
        }
    }

    private fun drawMandelbrot(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = when (d) { StarDensity.LOW -> 36; StarDensity.NORMAL -> 50; StarDensity.HIGH -> 64 }
        val rows = when (d) { StarDensity.LOW -> 20; StarDensity.NORMAL -> 28; StarDensity.HIGH -> 36 }
        val zoom = (((t * 2.8) % 5.5) + 5.5) % 5.5
        val scale = 2.6 / 2.2.pow(zoom)
        val cw = w / cols + 0.6f; val ch = h / rows + 0.6f; val maxIt = 22
        for (y in 0 until rows) {
            val ci = 0.131825904205330 + (y.toDouble() / rows - 0.5) * scale * 0.72
            for (x in 0 until cols) {
                val cr = -0.743643887037151 + (x.toDouble() / cols - 0.5) * scale * 1.25
                var zx = 0.0; var zy = 0.0; var it = 0
                while (zx * zx + zy * zy < 4.0 && it < maxIt) {
                    val tmp = zx * zx - zy * zy + cr; zy = 2.0 * zx * zy + ci; zx = tmp; it++
                }
                if (it < maxIt) {
                    fillPaint.color = pal.ramp(it.toDouble() / maxIt)
                    c.drawRect(x * w / cols, y * h / rows, x * w / cols + cw, y * h / rows + ch, fillPaint)
                }
            }
        }
    }

    private fun drawSierpinski(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.52f; val R = min(w, h) * 0.44f; val rot = sin(t * 2.2) * 0.25
        val pts = Array(3) { i ->
            val a = -PI / 2 + i * (2 * PI / 3) + rot
            (cx + cos(a).toFloat() * R) to (cy + sin(a).toFloat() * R)
        }
        val depth = when (d) { StarDensity.LOW -> 4; StarDensity.NORMAL -> 5; StarDensity.HIGH -> 6 }
        var tris = listOf(Triple(pts[0], pts[1], pts[2]))
        repeat(depth) {
            val next = ArrayList<Triple<Pair<Float,Float>, Pair<Float,Float>, Pair<Float,Float>>>(tris.size * 3)
            for ((a, b, cc) in tris) {
                val ab = ((a.first + b.first) * 0.5f) to ((a.second + b.second) * 0.5f)
                val bc = ((b.first + cc.first) * 0.5f) to ((b.second + cc.second) * 0.5f)
                val ca = ((cc.first + a.first) * 0.5f) to ((cc.second + a.second) * 0.5f)
                next.add(Triple(a, ab, ca)); next.add(Triple(ab, b, bc)); next.add(Triple(ca, bc, cc))
            }
            tris = next
        }
        path.reset()
        for ((a, b, cc) in tris) {
            path.moveTo(a.first, a.second); path.lineTo(b.first, b.second); path.lineTo(cc.first, cc.second); path.close()
        }
        strokePaint.color = pal.primaryText; strokePaint.strokeWidth = 1.1f; c.drawPath(path, strokePaint)
    }

    private fun drawDragonCurve(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val maxOrd = when (d) { StarDensity.LOW -> 9; StarDensity.NORMAL -> 10; StarDensity.HIGH -> 11 }
        val ord = 4 + (((t * 5.0).toInt() % (maxOrd - 3) + (maxOrd - 3)) % (maxOrd - 3))
        var turns = BooleanArray(0)
        repeat(ord) {
            val next = BooleanArray(turns.size * 2 + 1)
            turns.copyInto(next, 0)
            next[turns.size] = true
            for (i in turns.indices) next[turns.size + 1 + i] = !turns[turns.size - 1 - i]
            turns = next
        }
        val len = (min(w, h) * 0.58 / 1.42.pow(ord)).toFloat()
        var x = w * 0.34f; var y = h * 0.54f; var dir = 0
        val dx = floatArrayOf(len, 0f, -len, 0f); val dy = floatArrayOf(0f, len, 0f, -len)
        path.reset(); path.moveTo(x, y)
        for (right in turns) { x += dx[dir]; y += dy[dir]; path.lineTo(x, y); dir = (dir + if (right) 1 else 3) and 3 }
        strokePaint.color = pal.primaryText; strokePaint.strokeWidth = 1.6f; c.drawPath(path, strokePaint)
    }

    private fun drawFractalTree(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val maxDepth = when (d) { StarDensity.LOW -> 7; StarDensity.NORMAL -> 8; StarDensity.HIGH -> 9 }
        val sway = sin(t * 5.0) * 0.14
        fun branch(x: Float, y: Float, len: Float, ang: Double, dep: Int) {
            val nx = x + cos(ang).toFloat() * len; val ny = y + sin(ang).toFloat() * len
            strokePaint.color = if (dep <= 2) pal.accent else pal.shaded(dep % 6, 0.9)
            strokePaint.strokeWidth = max(1f, dep * 0.9f)
            c.drawLine(x, y, nx, ny, strokePaint)
            if (dep > 0) {
                branch(nx, ny, len * 0.72f, ang - 0.44 + sway, dep - 1)
                branch(nx, ny, len * 0.72f, ang + 0.44 + sway, dep - 1)
            }
        }
        branch(w * 0.5f, h * 0.92f, min(w, h) * 0.24f, -PI / 2, maxDepth)
    }

    private fun drawKochSnowflake(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val R = min(w, h) * 0.38f; val rot = t * 2.4
        var pts = ArrayList<Pair<Float,Float>>()
        for (i in 0 until 3) {
            val a = rot - PI / 2 + i * (2 * PI / 3)
            pts.add((cx + cos(a).toFloat() * R) to (cy + sin(a).toFloat() * R))
        }
        repeat(if (d == StarDensity.LOW) 2 else 3) {
            val next = ArrayList<Pair<Float,Float>>(pts.size * 4)
            for (i in pts.indices) {
                val a = pts[i]; val b = pts[(i + 1) % pts.size]
                val p1 = (a.first + (b.first - a.first) / 3f) to (a.second + (b.second - a.second) / 3f)
                val p3 = (a.first + (b.first - a.first) * 2f / 3f) to (a.second + (b.second - a.second) * 2f / 3f)
                val dx = p3.first - p1.first; val dy = p3.second - p1.second
                val pk = (p1.first + dx * 0.5f + dy * 0.866f) to (p1.second + dy * 0.5f - dx * 0.866f)
                next.add(a); next.add(p1); next.add(pk); next.add(p3)
            }
            pts = next
        }
        path.reset()
        for ((i, p) in pts.withIndex()) if (i == 0) path.moveTo(p.first, p.second) else path.lineTo(p.first, p.second)
        path.close()
        strokePaint.color = pal.primaryText; strokePaint.strokeWidth = 2f; c.drawPath(path, strokePaint)
    }

    private fun drawHopalong(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val scale = min(w, h) * 0.032f
        val a = 0.8 + 0.6 * sin(t * 1.4); val b = 0.99; val cc = 0.25 + 0.5 * cos(t * 1.1)
        var x = 0.0; var y = 0.0
        val count = when (d) { StarDensity.LOW -> 500; StarDensity.NORMAL -> 900; StarDensity.HIGH -> 1400 }
        path.reset()
        repeat(count) {
            val nx = y - (if (x < 0) -1.0 else 1.0) * sqrt(abs(b * x - cc))
            val ny = a - x; x = nx; y = ny
            val sx = cx + x.toFloat() * scale; val sy = cy + y.toFloat() * scale
            if (sx in 0f..w && sy in 0f..h) path.addRect(sx, sy, sx + 2.5f, sy + 2.5f, Path.Direction.CW)
        }
        fillPaint.color = pal.primaryText; c.drawPath(path, fillPaint)
    }

    private fun drawLorenz(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val scale = min(w, h) * 0.015f
        val steps = when (d) { StarDensity.LOW -> 420; StarDensity.NORMAL -> 700; StarDensity.HIGH -> 1000 }
        var x = 0.1; var y = 0.0; var z = 0.0; val rot = t * 4.0
        path.reset()
        for (i in 0 until steps) {
            val dx = 10.0 * (y - x); val dy = x * (28.0 - z) - y; val dz = x * y - 8.0 / 3.0 * z
            x += dx * 0.008; y += dy * 0.008; z += dz * 0.008
            val rx = x * cos(rot) + (z - 25.0) * sin(rot)
            val sx = cx + rx.toFloat() * scale; val sy = cy + y.toFloat() * scale
            if (i == 0) path.moveTo(sx, sy) else path.lineTo(sx, sy)
        }
        strokePaint.color = pal.primaryText; strokePaint.strokeWidth = 1.5f; c.drawPath(path, strokePaint)
    }

    private fun drawRossler(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.54f; val scale = min(w, h) * 0.025f
        val steps = when (d) { StarDensity.LOW -> 420; StarDensity.NORMAL -> 700; StarDensity.HIGH -> 1000 }
        var x = 0.1; var y = 0.0; var z = 0.0; val rot = t * 3.8
        path.reset()
        for (i in 0 until steps) {
            val dx = -y - z; val dy = x + 0.2 * y; val dz = 0.2 + z * (x - 5.7)
            x += dx * 0.035; y += dy * 0.035; z += dz * 0.035
            val rx = x * cos(rot) - y * sin(rot); val ry = x * sin(rot) + y * cos(rot) - z * 0.45
            val sx = cx + rx.toFloat() * scale; val sy = cy + ry.toFloat() * scale * 0.72f
            if (i == 0) path.moveTo(sx, sy) else path.lineTo(sx, sy)
        }
        strokePaint.color = pal.accent; strokePaint.strokeWidth = 1.5f; c.drawPath(path, strokePaint)
    }

    private fun drawHarmonograph(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val amp = min(w, h) * 0.36f
        val steps = when (d) { StarDensity.LOW -> 320; StarDensity.NORMAL -> 520; StarDensity.HIGH -> 720 }
        val p1 = t * 4.5; val p2 = t * 3.1
        path.reset()
        for (i in 0..steps) {
            val u = i * 0.045; val dec = exp(-u * 0.045)
            val x = (sin(u * 2.01 + p1) + sin(u * 3.0 + p2)) * 0.5 * dec
            val y = (sin(u * 3.02 + p2 * 0.7) + cos(u * 2.0 - p1 * 0.4)) * 0.5 * dec
            if (i == 0) path.moveTo(cx + x.toFloat() * amp, cy + y.toFloat() * amp)
            else path.lineTo(cx + x.toFloat() * amp, cy + y.toFloat() * amp)
        }
        strokePaint.color = withAlpha(pal.primaryText, 0.9); strokePaint.strokeWidth = 1.4f; c.drawPath(path, strokePaint)
    }

    private fun drawPendulumWave(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val count = when (d) { StarDensity.LOW -> 10; StarDensity.NORMAL -> 15; StarDensity.HIGH -> 21 }
        val ay = h * 0.12f; strokePaint.strokeWidth = 1.2f; strokePaint.color = withAlpha(pal.borderInner, 0.55)
        for (i in 0 until count) {
            val f = i.toDouble() / max(1, count - 1)
            val len = h * (0.24 + f * 0.56).toFloat()
            val ang = sin(t * (10.0 + i * 0.65)) * 0.42
            val bx = w * 0.5f + sin(ang).toFloat() * len; val by = ay + cos(ang).toFloat() * len
            c.drawLine(w * 0.5f, ay, bx, by, strokePaint)
            fillPaint.color = pal.shaded(i % 6, 1.0); c.drawCircle(bx, by, 10f, fillPaint)
        }
    }

    private fun drawOrbits(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val maxR = min(w, h) * 0.42f; val sunR = maxR * 0.11f
        fillPaint.color = pal.accent; c.drawCircle(cx, cy, sunR, fillPaint)
        val planets = when (d) { StarDensity.LOW -> 4; StarDensity.NORMAL -> 6; StarDensity.HIGH -> 8 }
        strokePaint.color = withAlpha(pal.borderInner, 0.5); strokePaint.strokeWidth = 1.2f
        for (i in 1..planets) {
            val r = maxR * (i.toFloat() / planets) * 0.94f + sunR * 0.5f
            c.drawOval(cx - r, cy - r * 0.62f, cx + r, cy + r * 0.62f, strokePaint)
            val ang = t * (16.0 / (i + 1.2)) + i * 1.3
            fillPaint.color = pal.shaded(i % 6, 1.0)
            c.drawCircle(cx + cos(ang).toFloat() * r, cy + sin(ang).toFloat() * r * 0.62f, (5 + (i % 3) * 4).toFloat(), fillPaint)
        }
    }

    private fun drawHelix(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val rungs = when (d) { StarDensity.LOW -> 16; StarDensity.NORMAL -> 24; StarDensity.HIGH -> 32 }
        val amp = min(w, h) * 0.22f; strokePaint.strokeWidth = 2f
        for (i in 0 until rungs) {
            val f = i.toDouble() / (rungs - 1); val x = w * (0.10 + f * 0.80).toFloat()
            val ang = f * PI * 4.0 + t * 12.0
            val y1 = h * 0.5f + sin(ang).toFloat() * amp; val y2 = h * 0.5f + sin(ang + PI).toFloat() * amp
            val z = cos(ang)
            strokePaint.color = withAlpha(pal.borderInner, 0.45 + 0.5 * abs(z)); c.drawLine(x, y1, x, y2, strokePaint)
            fillPaint.color = pal.shaded(0, 0.5 + 0.5 * max(0.0, z)); c.drawCircle(x, y1, (6 + z * 3).toFloat(), fillPaint)
            fillPaint.color = pal.shaded(4, 0.5 + 0.5 * max(0.0, -z)); c.drawCircle(x, y2, (6 - z * 3).toFloat(), fillPaint)
        }
    }

    private fun drawCubeField(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val focal = min(w, h) * 0.85f
        val count = when (d) { StarDensity.LOW -> 10; StarDensity.NORMAL -> 16; StarDensity.HIGH -> 22 }
        val cube = arrayOf(
            Vec3(-0.45,-0.45,-0.45), Vec3(0.45,-0.45,-0.45), Vec3(0.45,0.45,-0.45), Vec3(-0.45,0.45,-0.45),
            Vec3(-0.45,-0.45,0.45), Vec3(0.45,-0.45,0.45), Vec3(0.45,0.45,0.45), Vec3(-0.45,0.45,0.45)
        )
        val edges = arrayOf(0 to 1,1 to 2,2 to 3,3 to 0,4 to 5,5 to 6,6 to 7,7 to 4,0 to 4,1 to 5,2 to 6,3 to 7)
        val rng = RetroRng(0xC0BE_1996L); strokePaint.strokeWidth = 1.6f
        for (i in 0 until count) {
            val bx = (rng.nextUnit() - 0.5) * 8.0; val by = (rng.nextUnit() - 0.5) * 4.5
            val z = 1.0 + (1.0 - (((t * 2.2 + rng.nextUnit()) % 1.0) + 1.0) % 1.0) * 10.0
            val pts = cube.map { v ->
                val r = v.rotated(t * 6.0 + i, t * 8.0 + i * 0.7, 0.0)
                val s = focal / max(0.3, r.z + z)
                (cx + ((r.x + bx) * s).toFloat()) to (cy + ((r.y + by) * s).toFloat())
            }
            path.reset()
            for ((a, b) in edges) { path.moveTo(pts[a].first, pts[a].second); path.lineTo(pts[b].first, pts[b].second) }
            strokePaint.color = pal.shaded(i % 6, max(0.2, 1.0 - z / 11.0)); c.drawPath(path, strokePaint)
        }
    }

    private fun drawCitySkyline(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val srng = RetroRng(0xC171_1995L); path.reset()
        repeat(60) {
            val sx = (srng.nextUnit() * w).toFloat(); val sy = (srng.nextUnit() * h * 0.52).toFloat()
            path.addRect(sx, sy, sx + 2f, sy + 2f, Path.Direction.CW)
        }
        fillPaint.color = pal.starMid; c.drawPath(path, fillPaint)
        fillPaint.color = pal.accent; c.drawCircle(w * 0.78f, h * 0.18f, min(w, h) * 0.06f, fillPaint)
        for (layer in 0..1) {
            val count = if (d == StarDensity.LOW) 10 else 16
            val scroll = (((t * (if (layer == 0) 4.0 else 10.0)) % 1.0) + 1.0) % 1.0
            val bw = w / (count - 2)
            val rng = RetroRng(0x9900L + layer * 77L)
            val hs = FloatArray(count) { (h * ((if (layer == 0) 0.25 else 0.16) + rng.nextUnit() * 0.34)).toFloat() }
            for (i in 0 until count) {
                val x = (i - scroll.toFloat()) * bw; val y = h - hs[i]
                fillPaint.color = if (layer == 0) pal.shaded(5, 0.22) else Color.rgb(15, 15, 15)
                c.drawRect(x, y, x + bw + 1f, h, fillPaint)
                strokePaint.color = withAlpha(pal.borderInner, 0.45); strokePaint.strokeWidth = 1f
                c.drawRect(x, y, x + bw + 1f, h, strokePaint)
                if (layer == 1) {
                    path.reset(); var wr = 0; var wy = y + 12f
                    while (wy < h - 18f) {
                        var wx = x + 10f
                        while (wx < x + bw - 14f) {
                            if ((wr + i + (t * 2.0).toInt()) % 5 != 0) path.addRect(wx, wy, wx + 6f, wy + 8f, Path.Direction.CW)
                            wx += 14f; wr++
                        }
                        wy += 16f
                    }
                    fillPaint.color = withAlpha(pal.accent, 0.75); c.drawPath(path, fillPaint)
                }
            }
        }
    }

    private fun drawRaindropsGlass(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val drops = when (d) { StarDensity.LOW -> 18; StarDensity.NORMAL -> 30; StarDensity.HIGH -> 44 }
        val rng = RetroRng(0xD209_1997L)
        for (i in 0 until drops) {
            val x = (rng.nextUnit() * w).toFloat()
            val y = ((((t * (0.25 + rng.nextUnit() * 0.55) * 3.0 + rng.nextUnit() * 5.0) % 1.0) + 1.0) % 1.0 * h).toFloat()
            val r = (4.0 + rng.nextUnit() * 7.0).toFloat()
            strokePaint.color = withAlpha(pal.primaryText, 0.28); strokePaint.strokeWidth = r * 0.6f
            c.drawLine(x, max(0f, y - r * 5.5f), x, y, strokePaint)
            fillPaint.color = pal.shaded(i % 6, 0.68); c.drawOval(x - r, y - r * 1.2f, x + r, y + r * 1.2f, fillPaint)
            fillPaint.color = pal.starNear; c.drawCircle(x - r * 0.1f, y - r * 0.3f, r * 0.25f, fillPaint)
        }
    }

    private fun drawBounceBall(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val r = min(w, h) * 0.16f
        val cx = (r + StarSimulation.triangleBounce(t * 2.6) * max(1f, w - r * 2)).toFloat()
        val cy = h - r - 12f - abs(sin(t * 8.0)).toFloat() * h * 0.58f
        val rot = t * 14.0; val grid = if (d == StarDensity.LOW) 6 else 8
        fillPaint.color = withAlpha(pal.borderInner, 0.45); c.drawOval(cx - r * 0.9f, h - 18f, cx + r * 0.9f, h - 4f, fillPaint)
        for (lat in 0 until grid) {
            val p0 = -PI / 2 + lat.toDouble() / grid * PI; val p1 = -PI / 2 + (lat + 1).toDouble() / grid * PI
            for (lon in 0 until grid * 2) {
                val l0 = lon.toDouble() / grid * PI + rot; val l1 = (lon + 1).toDouble() / grid * PI + rot
                val zm = cos((p0 + p1) * 0.5) * sin((l0 + l1) * 0.5)
                if (zm < -0.15) continue
                val xm = cos((p0 + p1) * 0.5) * cos((l0 + l1) * 0.5)
                path.reset()
                path.moveTo(cx + (cos(p0) * cos(l0)).toFloat() * r, cy + sin(p0).toFloat() * r)
                path.lineTo(cx + (cos(p0) * cos(l1)).toFloat() * r, cy + sin(p0).toFloat() * r)
                path.lineTo(cx + (cos(p1) * cos(l1)).toFloat() * r, cy + sin(p1).toFloat() * r)
                path.lineTo(cx + (cos(p1) * cos(l0)).toFloat() * r, cy + sin(p1).toFloat() * r)
                path.close()
                val shade = max(0.28, zm * 0.95 + xm * 0.15)
                fillPaint.color = if (((lat + lon) and 1) == 0) pal.shaded(1, shade) else pal.shaded(5, shade * 0.85)
                c.drawPath(path, fillPaint)
            }
        }
    }

    private fun drawBreakout(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = 10; val rows = if (d == StarDensity.LOW) 4 else 5
        val bw = w / cols; val bh = h * 0.055f; val top = h * 0.10f
        val bx = (StarSimulation.triangleBounce(t * 4.4) * (w - 20f) + 10f).toFloat()
        val by = (h * 0.34 + StarSimulation.triangleBounce(t * 5.8 + 0.3) * h * 0.50).toFloat()
        for (r in 0 until rows) for (col in 0 until cols) {
            if ((r * 3 + col + (t * 2.0).toInt()) % 7 == 0) continue
            fillPaint.color = pal.shaded(r % 6, 0.92)
            c.drawRect(col * bw + 4f, top + r * bh + 4f, (col + 1) * bw - 4f, top + (r + 1) * bh - 4f, fillPaint)
        }
        val pw = w * 0.16f; val px = (bx - pw * 0.5f).coerceIn(0f, max(0f, w - pw))
        fillPaint.color = pal.primaryText; c.drawRect(px, h * 0.90f, px + pw, h * 0.90f + 14f, fillPaint)
        fillPaint.color = pal.accent; c.drawCircle(bx, by, 9f, fillPaint)
    }

    private fun drawPong(c: Canvas, w: Float, h: Float, t: Double, pal: DisplayPalette) {
        val bx = (StarSimulation.triangleBounce(t * 5.2) * (w - 84f) + 42f).toFloat()
        val by = (StarSimulation.triangleBounce(t * 3.7 + 0.25) * (h - 32f) + 16f).toFloat()
        val ph = h * 0.18f
        val p1y = (by - ph * 0.5f + sin(t * 8.0).toFloat() * 18f).coerceIn(12f, max(12f, h - ph - 12f))
        val p2y = (by - ph * 0.5f - cos(t * 7.0).toFloat() * 18f).coerceIn(12f, max(12f, h - ph - 12f))
        fillPaint.color = withAlpha(pal.borderInner, 0.65)
        var y = 12f; while (y < h - 12f) { c.drawRect(w * 0.5f - 3f, y, w * 0.5f + 3f, y + 18f, fillPaint); y += 32f }
        fillPaint.color = pal.primaryText
        c.drawRect(24f, p1y, 38f, p1y + ph, fillPaint); c.drawRect(w - 38f, p2y, w - 24f, p2y + ph, fillPaint)
        fillPaint.color = pal.accent; c.drawRect(bx - 8f, by - 8f, bx + 8f, by + 8f, fillPaint)
    }

    private fun drawSnake(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = 28; val rows = 16; val cw = w / cols; val ch = h / rows
        val len = when (d) { StarDensity.LOW -> 14; StarDensity.NORMAL -> 22; StarDensity.HIGH -> 30 }
        val step = (t * 48.0).toInt()
        for (i in 0 until len) {
            val k = step - i
            val gx = ((k + (k / cols) % 2 * (cols - 1 - 2 * (k % cols))) % cols + cols) % cols
            val gy = ((k / cols) % rows + rows) % rows
            fillPaint.color = pal.shaded(if (i == 0) 3 else 2, 0.35 + (1.0 - i.toDouble() / len) * 0.68)
            c.drawRect(gx * cw + 2f, gy * ch + 2f, (gx + 1) * cw - 2f, (gy + 1) * ch - 2f, fillPaint)
        }
        val fx = ((step / 4 + 7) % cols + cols) % cols; val fy = ((step / 6 + 5) % rows + rows) % rows
        fillPaint.color = pal.shaded(1, 1.0); c.drawOval(fx * cw + 4f, fy * ch + 4f, (fx + 1) * cw - 4f, (fy + 1) * ch - 4f, fillPaint)
    }

    private fun drawLangtonsAnt(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = 38; val rows = 24; val grid = BooleanArray(cols * rows)
        var x = cols / 2; var y = rows / 2; var dir = 0
        val maxS = when (d) { StarDensity.LOW -> 320; StarDensity.NORMAL -> 620; StarDensity.HIGH -> 950 }
        val steps = 40 + (((t * 140.0).toInt() % maxS + maxS) % maxS)
        val dx = intArrayOf(0, 1, 0, -1); val dy = intArrayOf(-1, 0, 1, 0)
        repeat(steps) {
            val idx = y * cols + x; val on = grid[idx]
            dir = (dir + if (on) 3 else 1) and 3; grid[idx] = !on
            x = (x + dx[dir] + cols) % cols; y = (y + dy[dir] + rows) % rows
        }
        val cw = w / cols; val ch = h / rows; path.reset()
        for (r in 0 until rows) for (col in 0 until cols) if (grid[r * cols + col]) {
            path.addRect(col * cw + 1f, r * ch + 1f, (col + 1) * cw - 1f, (r + 1) * ch - 1f, Path.Direction.CW)
        }
        fillPaint.color = pal.primaryText; c.drawPath(path, fillPaint)
        fillPaint.color = pal.accent; c.drawRect(x * cw, y * ch, (x + 1) * cw, (y + 1) * ch, fillPaint)
    }

    private fun drawCircuit(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val traces = when (d) { StarDensity.LOW -> 16; StarDensity.NORMAL -> 26; StarDensity.HIGH -> 38 }
        val prog = ((t * 4.0) % 1.0 + 1.0) % 1.0
        val rng = RetroRng(0x1998_FCB1L); path.reset(); path2.reset()
        for (i in 0 until traces) {
            var x = ((0.05 + rng.nextUnit() * 0.90) * w).toFloat(); var y = ((0.05 + rng.nextUnit() * 0.90) * h).toFloat()
            path.moveTo(x, y); path2.addCircle(x, y, 4f, Path.Direction.CW)
            val segs = 3 + rng.nextInt(4); val vis = max(1, (segs * min(1.0, prog * 1.4)).toInt())
            for (s in 0 until vis) {
                val len = ((30.0 + rng.nextUnit() * 110.0) * (min(w, h) / 720.0)).toFloat()
                if ((s + i) % 2 == 0) x += (if (rng.nextUnit() < 0.5) -1 else 1) * len
                else y += (if (rng.nextUnit() < 0.5) -1 else 1) * len
                path.lineTo(x, y)
            }
            path2.addCircle(x, y, 4f, Path.Direction.CW)
        }
        strokePaint.color = withAlpha(pal.primaryText, 0.75); strokePaint.strokeWidth = 2f; c.drawPath(path, strokePaint)
        fillPaint.color = pal.accent; c.drawPath(path2, fillPaint)
    }

    private fun drawSonar(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val maxR = hypot(w, h) * 0.54f
        val rings = when (d) { StarDensity.LOW -> 3; StarDensity.NORMAL -> 5; StarDensity.HIGH -> 7 }
        for (i in 0 until rings) {
            val f = (((t * 4.5 + i.toDouble() / rings) % 1.0) + 1.0) % 1.0
            strokePaint.color = withAlpha(pal.primaryText, (1.0 - f) * (1.0 - f))
            strokePaint.strokeWidth = (1.5 + (1.0 - f) * 4.5).toFloat()
            c.drawCircle(cx, cy, maxR * f.toFloat(), strokePaint)
        }
        fillPaint.color = pal.accent; c.drawCircle(cx, cy, 6f, fillPaint)
    }

    private fun drawTVStatic(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cell = when (d) { StarDensity.LOW -> 16; StarDensity.NORMAL -> 12; StarDensity.HIGH -> 9 }
        val cols = (w / cell).toInt() + 1; val rows = (h / cell).toInt() + 1
        val rng = RetroRng((t * 240.0).toLong() * 2654435761L)
        path.reset(); path2.reset()
        for (r in 0 until rows) for (col in 0 until cols) {
            val v = rng.nextUnit()
            val x = (col * cell).toFloat(); val y = (r * cell).toFloat()
            if (v > 0.78) path.addRect(x, y, x + cell, y + cell, Path.Direction.CW)
            else if (v > 0.48) path2.addRect(x, y, x + cell, y + cell, Path.Direction.CW)
        }
        fillPaint.color = withAlpha(pal.starMid, 0.65); c.drawPath(path2, fillPaint)
        fillPaint.color = withAlpha(pal.starNear, 0.85); c.drawPath(path, fillPaint)
        val barY = ((((t * 3.5) % 1.0) + 1.0) % 1.0 * h).toFloat()
        fillPaint.color = Color.argb(115, 0, 0, 0); c.drawRect(0f, barY, w, barY + h * 0.08f, fillPaint)
    }
}
