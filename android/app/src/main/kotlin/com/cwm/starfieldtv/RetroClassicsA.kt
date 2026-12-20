package com.cwm.starfieldtv

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/** 1991–1998 Classic Screensavers — Group A (25 modes). */
internal object RetroClassicsA {
    private val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val path = Path()
    private val path2 = Path()
    private val oval = RectF()
    private val lifeSeed = BooleanArray(40 * 24).also { arr ->
        val rng = RetroRng(0x1992_11FEL)
        for (i in arr.indices) arr[i] = rng.nextUnit() < 0.34
    }

    fun draw(mode: ScreensaverMode, canvas: Canvas, w: Float, h: Float, elapsed: Double, density: StarDensity, pal: DisplayPalette, clockText: String) {
        when (mode) {
            ScreensaverMode.BEZIER -> drawBezier(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.MARQUEE -> drawMarquee(canvas, w, h, elapsed, pal, if (clockText.isEmpty()) "STARFIELD.EXE" else clockText)
            ScreensaverMode.FISH_TANK -> drawFishTank(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.MOIRE -> drawMoire(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.KALEIDOSCOPE -> drawKaleidoscope(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.GAME_OF_LIFE -> drawGameOfLife(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.PLASMA -> drawPlasma(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.FIREWORKS -> drawFireworks(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.TUNNEL_3D -> drawTunnel3D(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.LISSAJOUS -> drawLissajous(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.FIRE -> drawFire(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.RAIN -> drawRain(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.SNOWFALL -> drawSnowfall(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.LIGHTNING -> drawLightning(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.SPIROGRAPH -> drawSpirograph(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.RADAR -> drawRadar(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.BOUNCING_CLOCK -> drawBouncingClock(canvas, w, h, elapsed, pal, if (clockText.isEmpty()) "STARFIELD" else clockText)
            ScreensaverMode.RASTER_BARS -> drawRasterBars(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.RIBBONS -> drawRibbons(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.SPIRAL -> drawSpiral(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.SWIRL -> drawSwirl(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.WAVES -> drawWaves(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.CHECKERBOARD -> drawCheckerboard(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.GRID_FLIGHT -> drawGridFlight(canvas, w, h, elapsed, density, pal)
            ScreensaverMode.STARBURST -> drawStarburst(canvas, w, h, elapsed, density, pal)
            else -> Unit
        }
    }

    private fun drawBezier(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val count = when (d) { StarDensity.LOW -> 12; StarDensity.NORMAL -> 20; StarDensity.HIGH -> 30 }
        for (g in 0 until 2) {
            val phase = g * 1.9
            val tr = pal.mystifyTrails[g % pal.mystifyTrails.size]
            for (i in 0 until count) {
                val st = t * 1.8 - i * 0.045 + phase
                fun px(k: Double) = (StarSimulation.triangleBounce(sin(st * (1.1 + k * 0.37) + k) * 0.5 + st * (0.28 + k * 0.09)) * (w - 40) + 20).toFloat()
                fun py(k: Double) = (StarSimulation.triangleBounce(cos(st * (0.9 + k * 0.43) + k * 1.7) * 0.5 + st * (0.31 - k * 0.07)) * (h - 40) + 20).toFloat()
                path.reset()
                path.moveTo(px(0.2), py(0.2))
                path.cubicTo(px(0.9), py(0.9), px(1.7), py(1.7), px(2.4), py(2.4))
                val f = 1.0 - i.toDouble() / count
                val base = if (i < 3) tr.lead else if (i < count / 2) tr.mid else tr.tail
                strokePaint.color = withAlpha(base, 0.25 + 0.75 * f)
                strokePaint.strokeWidth = if (i < 2) 2.6f else 1.4f
                c.drawPath(path, strokePaint)
            }
        }
    }

    private fun drawMarquee(c: Canvas, w: Float, h: Float, t: Double, pal: DisplayPalette, text: String) {
        val banner = "  $text  ·  1995 CRT  ·  $text  ".uppercase()
        val unit = max(10f, min(w, h) * 0.022f)
        val gw = unit * 6f
        val totalW = banner.length * gw
        val scroll = ((t * 140.0 * unit * 0.06) % (totalW + w)).toFloat()
        val sx = w - scroll
        val by = h * 0.5f - unit * 3.5f + sin(t * 6.0).toFloat() * h * 0.08f
        path.reset(); path2.reset()
        for ((i, ch) in banner.withIndex()) {
            val x0 = sx + i * gw
            if (x0 + gw < 0 || x0 > w) continue
            val rows = RetroFont5x7.glyphs[ch] ?: continue
            for ((r, bits) in rows.withIndex()) for (b in 0 until 5) {
                if (((bits ushr (4 - b)) and 1) == 1) {
                    val rx = x0 + b * unit; val ry = by + r * unit
                    path.addRect(rx, ry, rx + unit * 0.84f, ry + unit * 0.84f, Path.Direction.CW)
                    path2.addRect(rx + 2f, ry + 2f, rx + 2f + unit * 0.84f, ry + 2f + unit * 0.84f, Path.Direction.CW)
                }
            }
        }
        fillPaint.color = pal.borderInner; c.drawPath(path2, fillPaint)
        fillPaint.color = pal.primaryText; c.drawPath(path, fillPaint)
    }

    private fun drawFishTank(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        fillPaint.color = pal.shaded(5, 0.10); c.drawRect(0f, 0f, w, h, fillPaint)
        fillPaint.color = pal.shaded(3, 0.24); c.drawRect(0f, h * 0.90f, w, h, fillPaint)
        val rng = RetroRng(0xF154_1991L)
        val kelpCount = when (d) { StarDensity.LOW -> 6; StarDensity.NORMAL -> 10; StarDensity.HIGH -> 14 }
        strokePaint.strokeWidth = 4f
        for (i in 0 until kelpCount) {
            val kx = ((0.06 + i.toDouble() / kelpCount * 0.88 + rng.nextUnit() * 0.04) * w).toFloat()
            val kh = (h * (0.18 + rng.nextUnit() * 0.26)).toFloat()
            path.reset(); path.moveTo(kx, h * 0.92f)
            for (s in 1..8) {
                val f = s / 8.0
                path.lineTo(kx + (sin(t * 7.0 + i * 1.1 + f * 3.2) * 18.0 * f).toFloat(), (h * 0.92f - kh * f).toFloat())
            }
            strokePaint.color = pal.shaded(2, 0.65); c.drawPath(path, strokePaint)
        }
        strokePaint.strokeWidth = 1.4f; strokePaint.color = withAlpha(pal.primaryText, 0.6)
        val bubbles = if (d == StarDensity.LOW) 12 else 24
        for (i in 0 until bubbles) {
            val bx = ((rng.nextUnit() * 0.92 + 0.04) * w + sin(t * 9.0 + i) * 8.0).toFloat()
            val by = ((1.0 - (((t * (1.2 + rng.nextUnit() * 0.8) + rng.nextUnit()) % 1.0) + 1.0) % 1.0) * h * 0.90).toFloat()
            val r = (3.0 + rng.nextUnit() * 6.0).toFloat()
            c.drawCircle(bx, by, r, strokePaint)
        }
        val fishCount = when (d) { StarDensity.LOW -> 5; StarDensity.NORMAL -> 9; StarDensity.HIGH -> 14 }
        for (i in 0 until fishCount) {
            val dir = if (i % 2 == 0) 1f else -1f
            val speed = 0.85 + rng.nextUnit() * 0.9
            val rawX = (((t * speed + rng.nextUnit() * 10.0) % 1.3) + 1.3) % 1.3 - 0.15
            val fx = ((if (dir > 0) rawX else 1.0 - rawX) * w).toFloat()
            val fy = ((0.14 + rng.nextUnit() * 0.64) * h + sin(t * 8.0 + i * 2.1) * 14.0).toFloat()
            val s = (14.0 + rng.nextUnit() * 20.0).toFloat()
            val wag = (sin(t * 24.0 + i * 3.0) * s * 0.18).toFloat()
            oval.set(fx - s, fy - s * 0.52f, fx + s, fy + s * 0.52f)
            fillPaint.color = pal.shaded(i % 6, 0.95); c.drawOval(oval, fillPaint)
            path.reset()
            path.moveTo(fx - dir * s * 0.85f, fy)
            path.lineTo(fx - dir * s * 1.55f, fy - s * 0.52f + wag)
            path.lineTo(fx - dir * s * 1.55f, fy + s * 0.52f + wag)
            path.close()
            fillPaint.color = pal.shaded(i % 6, 0.72); c.drawPath(path, fillPaint)
            fillPaint.color = Color.BLACK; c.drawCircle(fx + dir * s * 0.45f, fy - s * 0.18f, 2.5f, fillPaint)
        }
    }

    private fun drawMoire(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val maxR = hypot(w, h) * 0.68f
        val rings = when (d) { StarDensity.LOW -> 18; StarDensity.NORMAL -> 28; StarDensity.HIGH -> 40 }
        val spacing = maxR / rings
        val phase = (((t * 16.0) % 1.0 + 1.0) % 1.0).toFloat() * spacing
        val centers = arrayOf(
            w * (0.5f + 0.28f * cos(t * 3.2).toFloat()) to h * (0.5f + 0.24f * sin(t * 4.1).toFloat()),
            w * (0.5f + 0.28f * cos(t * 2.7 + 2.4).toFloat()) to h * (0.5f + 0.24f * sin(t * 3.5 + 1.5).toFloat()),
            w * (0.5f + 0.20f * sin(t * 4.6).toFloat()) to h * (0.5f + 0.22f * cos(t * 2.9).toFloat())
        )
        strokePaint.strokeWidth = 1.8f
        for ((idx, pt) in centers.withIndex()) {
            strokePaint.color = pal.shaded(idx * 2, 0.78)
            for (i in 0 until rings) c.drawCircle(pt.first, pt.second, i * spacing + phase, strokePaint)
        }
    }

    private fun drawKaleidoscope(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val rad = min(w, h) * 0.44f
        val folds = when (d) { StarDensity.LOW -> 6; StarDensity.NORMAL -> 8; StarDensity.HIGH -> 12 }
        strokePaint.strokeWidth = 2.2f
        for (k in 0 until 7) {
            val r1 = rad * (0.18 + 0.72 * (0.5 + 0.5 * sin(t * 3.1 + k * 1.3))).toFloat()
            val r2 = rad * (0.15 + 0.65 * (0.5 + 0.5 * cos(t * 2.7 + k * 2.1))).toFloat()
            val a1 = t * (2.4 + k * 0.4) + k; val a2 = -t * (1.8 + k * 0.3) + k * 0.7
            strokePaint.color = pal.shaded(k % 6, 0.9)
            path.reset()
            for (f in 0 until folds) {
                val base = f * (2.0 * PI / folds)
                for (m in doubleArrayOf(-1.0, 1.0)) {
                    path.moveTo(cx + cos(base + a1 * m).toFloat() * r1, cy + sin(base + a1 * m).toFloat() * r1)
                    path.lineTo(cx + cos(base + a2 * m).toFloat() * r2, cy + sin(base + a2 * m).toFloat() * r2)
                }
            }
            c.drawPath(path, strokePaint)
        }
    }

    private fun drawGameOfLife(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = 40; val rows = 24
        val gen = ((t * 22.0).toInt() % 90 + 90) % 90
        var grid = lifeSeed.copyOf(); var next = BooleanArray(cols * rows)
        repeat(gen) {
            for (y in 0 until rows) for (x in 0 until cols) {
                var n = 0
                for (dy in -1..1) for (dx in -1..1) if (dx != 0 || dy != 0) {
                    if (grid[((y + dy + rows) % rows) * cols + ((x + dx + cols) % cols)]) n++
                }
                val alive = grid[y * cols + x]
                next[y * cols + x] = n == 3 || (alive && n == 2)
            }
            val tmp = grid; grid = next; next = tmp
        }
        val cw = w / cols; val ch = h / rows; val gap = if (d == StarDensity.HIGH) 1f else 2f
        path.reset(); path2.reset()
        for (y in 0 until rows) for (x in 0 until cols) {
            val l = x * cw + gap * 0.5f; val tp = y * ch + gap * 0.5f
            val r = l + max(1f, cw - gap); val b = tp + max(1f, ch - gap)
            if (grid[y * cols + x]) path.addRect(l, tp, r, b, Path.Direction.CW) else path2.addRect(l, tp, r, b, Path.Direction.CW)
        }
        fillPaint.color = withAlpha(pal.borderInner, 0.14); c.drawPath(path2, fillPaint)
        fillPaint.color = pal.primaryText; c.drawPath(path, fillPaint)
    }

    private fun drawPlasma(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = when (d) { StarDensity.LOW -> 32; StarDensity.NORMAL -> 44; StarDensity.HIGH -> 58 }
        val rows = when (d) { StarDensity.LOW -> 18; StarDensity.NORMAL -> 26; StarDensity.HIGH -> 34 }
        val cw = w / cols + 0.6f; val ch = h / rows + 0.6f; val time = t * 14.0
        for (y in 0 until rows) {
            val ny = y.toDouble() / rows * 6.0
            for (x in 0 until cols) {
                val nx = x.toDouble() / cols * 8.0
                val v = sin(nx + time * 0.6) + sin(ny * 1.1 - time * 0.5) + sin((nx + ny) * 0.65 + time * 0.45) + sin(hypot(nx - 4.0, ny - 3.0) * 1.4 - time * 0.7)
                fillPaint.color = pal.ramp((v + 4.0) * 0.125)
                c.drawRect(x * w / cols, y * h / rows, x * w / cols + cw, y * h / rows + ch, fillPaint)
            }
        }
    }

    private fun drawFireworks(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val bursts = when (d) { StarDensity.LOW -> 3; StarDensity.NORMAL -> 5; StarDensity.HIGH -> 7 }
        val sparks = if (d == StarDensity.LOW) 20 else 32
        for (b in 0 until bursts) {
            val period = 2.6 + (b % 3) * 0.7
            val raw = t * 8.0 + b * 1.37
            val local = ((raw % period) + period) % period
            val cycle = floor(raw / period).toLong()
            val rng = RetroRng(cycle * 7919L + b * 131L + 1994L)
            val tx = (0.14 + rng.nextUnit() * 0.72) * w
            val ty = (0.18 + rng.nextUnit() * 0.42) * h
            val colIdx = rng.nextInt(6)
            if (local < 0.65) {
                val f = local / 0.65
                val ry = (h * (1.0 - f) + ty * f).toFloat()
                strokePaint.color = pal.accent; strokePaint.strokeWidth = 2.5f
                c.drawLine(tx.toFloat(), ry + 18f, tx.toFloat(), ry, strokePaint)
            } else {
                val age = local - 0.65
                val fade = max(0.0, 1.0 - age / (period - 0.65))
                strokePaint.color = pal.shaded(colIdx, 0.4 + fade * 0.75, fade)
                strokePaint.strokeWidth = 2.2f
                path.reset()
                for (s in 0 until sparks) {
                    val ang = s.toDouble() / sparks * 2.0 * PI + rng.nextUnit() * 0.25
                    val spd = (60.0 + rng.nextUnit() * 140.0) * (min(w, h) / 600.0)
                    val sx = tx + cos(ang) * spd * age
                    val sy = ty + sin(ang) * spd * age + 68.0 * age * age
                    val pa = max(0.0, age - 0.09)
                    val px = tx + cos(ang) * spd * pa
                    val py = ty + sin(ang) * spd * pa + 68.0 * pa * pa
                    path.moveTo(px.toFloat(), py.toFloat()); path.lineTo(sx.toFloat(), sy.toFloat())
                }
                c.drawPath(path, strokePaint)
            }
        }
    }

    private fun drawTunnel3D(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val rings = when (d) { StarDensity.LOW -> 14; StarDensity.NORMAL -> 20; StarDensity.HIGH -> 26 }
        val segs = 16; val maxR = hypot(w, h) * 0.62f
        val travel = ((t * 8.0) % 1.0 + 1.0) % 1.0
        for (i in rings downTo 1) {
            val z = i - travel
            if (z <= 0.25) continue
            val r = (maxR / (z * 0.52)).toFloat(); val nz = z + 1.0; val rn = (maxR / (nz * 0.52)).toFloat()
            val ox = w * 0.5f + sin(t * 4.5 + z * 0.28).toFloat() * w * 0.08f
            val oy = h * 0.5f + cos(t * 3.7 + z * 0.24).toFloat() * h * 0.08f
            val ox2 = w * 0.5f + sin(t * 4.5 + nz * 0.28).toFloat() * w * 0.08f
            val oy2 = h * 0.5f + cos(t * 3.7 + nz * 0.24).toFloat() * h * 0.08f
            val shade = (1.0 - z / rings).coerceIn(0.16, 1.0)
            for (s in 0 until segs) {
                val a0 = s.toDouble() / segs * 2.0 * PI + t * 2.0
                val a1 = (s + 1).toDouble() / segs * 2.0 * PI + t * 2.0
                path.reset()
                path.moveTo(ox + cos(a0).toFloat() * r, oy + sin(a0).toFloat() * r)
                path.lineTo(ox + cos(a1).toFloat() * r, oy + sin(a1).toFloat() * r)
                path.lineTo(ox2 + cos(a1).toFloat() * rn, oy2 + sin(a1).toFloat() * rn)
                path.lineTo(ox2 + cos(a0).toFloat() * rn, oy2 + sin(a0).toFloat() * rn)
                path.close()
                val bright = ((s + i + (t * 8.0).toInt()) and 1) == 0
                fillPaint.color = pal.shaded(if (bright) 0 else 4, shade * if (bright) 0.95 else 0.35)
                c.drawPath(path, fillPaint)
            }
        }
    }

    private fun drawLissajous(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val rx = w * 0.38f; val ry = h * 0.38f
        val curves = when (d) { StarDensity.LOW -> 1; StarDensity.NORMAL -> 2; StarDensity.HIGH -> 3 }
        for (k in 0 until curves) {
            val a = 3.0 + k; val b = 4.0 + k; val delta = t * (4.0 + k * 1.1) + k * 0.9
            path.reset()
            for (i in 0..220) {
                val u = i / 220.0 * 2.0 * PI
                val px = cx + sin(a * u + delta).toFloat() * rx; val py = cy + sin(b * u).toFloat() * ry
                if (i == 0) path.moveTo(px, py) else path.lineTo(px, py)
            }
            strokePaint.color = pal.shaded(k * 2, 0.45); strokePaint.strokeWidth = 5f; c.drawPath(path, strokePaint)
            strokePaint.color = pal.shaded(k * 2, 1.0); strokePaint.strokeWidth = 2f; c.drawPath(path, strokePaint)
        }
    }

    private fun drawFire(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cols = when (d) { StarDensity.LOW -> 36; StarDensity.NORMAL -> 52; StarDensity.HIGH -> 68 }
        val rows = 28; val cw = w / cols + 0.6f; val ch = h / rows + 0.6f
        for (y in 0 until rows) {
            val ny = (rows - 1 - y).toDouble() / rows
            for (x in 0 until cols) {
                val nx = x.toDouble() / cols
                val wave = sin(nx * 18.0 + t * 22.0 + ny * 6.0) * 0.16 + sin(nx * 31.0 - t * 34.0 + ny * 11.0) * 0.10 + cos(nx * 9.0 + t * 14.0 - ny * 4.0) * 0.12
                val heat = ((1.0 - ny * 1.12) + wave * (0.4 + ny)).coerceIn(0.0, 1.0)
                if (heat <= 0.08) continue
                fillPaint.color = if (pal == DisplayPalette.EGA) {
                    when {
                        heat > 0.80 -> Color.WHITE
                        heat > 0.58 -> Color.rgb(255, 230, 64)
                        heat > 0.34 -> Color.rgb(255, 107, 13)
                        else -> Color.rgb(148, 15, 5)
                    }
                } else pal.ramp(heat)
                c.drawRect(x * w / cols, y * h / rows, x * w / cols + cw, y * h / rows + ch, fillPaint)
            }
        }
    }

    private fun drawRain(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val drops = when (d) { StarDensity.LOW -> 40; StarDensity.NORMAL -> 75; StarDensity.HIGH -> 115 }
        val rng = RetroRng(0x2A11_1994L)
        path.reset()
        for (i in 0 until drops) {
            val x0 = rng.nextUnit() * w
            val prog = (((t * (2.2 + rng.nextUnit() * 1.8) * 3.0 + rng.nextUnit() * 5.0) % 1.0) + 1.0) % 1.0
            val y = (prog * (h + 60) - 30).toFloat()
            val x = (x0 - prog * 28.0).toFloat()
            val len = (14.0 + rng.nextUnit() * 20.0).toFloat()
            path.moveTo(x, y); path.lineTo(x - 3f, y + len)
            if (i % 9 == 0 && prog > 0.80) {
                val r = ((prog - 0.80) / 0.20 * 34.0).toFloat()
                oval.set(x - r, h * 0.88f - r * 0.35f, x + r, h * 0.88f + r * 0.35f)
                strokePaint.color = withAlpha(pal.primaryText, 1.0 - r / 34.0); strokePaint.strokeWidth = 1.4f
                c.drawOval(oval, strokePaint)
            }
        }
        strokePaint.color = withAlpha(pal.primaryText, 0.68); strokePaint.strokeWidth = 1.4f; c.drawPath(path, strokePaint)
    }

    private fun drawSnowfall(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val flakes = when (d) { StarDensity.LOW -> 65; StarDensity.NORMAL -> 120; StarDensity.HIGH -> 185 }
        val rng = RetroRng(0x5100_1993L)
        path.reset(); path2.reset()
        for (i in 0 until flakes) {
            val depth = 0.35 + rng.nextUnit() * 0.65
            val bx = rng.nextUnit() * w
            val prog = (((t * depth * 2.4 + rng.nextUnit() * 8.0) % 1.0) + 1.0) % 1.0
            val px = ((((bx + sin(t * 7.0 * depth + i) * 22.0 * depth) % w) + w) % w).toFloat()
            val py = (prog * h).toFloat()
            val r = (depth * 4.2).toFloat()
            (if (depth > 0.68) path else path2).addCircle(px, py, r, Path.Direction.CW)
        }
        fillPaint.color = pal.starMid; c.drawPath(path2, fillPaint)
        fillPaint.color = pal.starNear; c.drawPath(path, fillPaint)
    }

    private fun drawLightning(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val raw = t * 9.0
        val cycle = floor(raw).toLong()
        val flash = ((raw % 1.0) + 1.0) % 1.0
        if (flash >= 0.72) return
        val fade = 1.0 - flash / 0.72
        fillPaint.color = withAlpha(pal.primaryText, fade * 0.14); c.drawRect(0f, 0f, w, h, fillPaint)
        path.reset(); path2.reset()
        val bolts = if (d == StarDensity.LOW) 1 else 2
        for (b in 0 until bolts) {
            val rng = RetroRng(cycle * 3571L + b * 991L + 42L)
            var x = ((0.20 + rng.nextUnit() * 0.60) * w).toFloat()
            var y = 0f
            path.moveTo(x, y)
            for (s in 1..14) {
                val nx = x + ((rng.nextUnit() - 0.5) * w * 0.09).toFloat()
                val ny = h * s / 14f
                path.lineTo(nx, ny)
                if (rng.nextUnit() < 0.35) {
                    path2.moveTo(nx, ny)
                    var bx = nx; var by = ny
                    repeat(4) {
                        bx += ((rng.nextUnit() - 0.5) * w * 0.08).toFloat(); by += h * 0.055f
                        path2.lineTo(bx, by)
                    }
                }
                x = nx; y = ny
            }
        }
        strokePaint.color = withAlpha(pal.primaryText, fade * 0.65); strokePaint.strokeWidth = 1.5f; c.drawPath(path2, strokePaint)
        strokePaint.color = withAlpha(pal.primaryText, fade * 0.45); strokePaint.strokeWidth = 8f; c.drawPath(path, strokePaint)
        strokePaint.color = withAlpha(pal.starNear, fade); strokePaint.strokeWidth = 2.5f; c.drawPath(path, strokePaint)
    }

    private fun drawSpirograph(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val scale = min(w, h) * 0.34f * 0.72f
        val layers = when (d) { StarDensity.LOW -> 1; StarDensity.NORMAL -> 2; StarDensity.HIGH -> 3 }
        strokePaint.strokeWidth = 1.8f
        for (l in 0 until layers) {
            val r = 0.28 + l * 0.09 + 0.08 * sin(t * 1.4 + l)
            val dd = 0.45 + 0.22 * cos(t * 1.9 + l * 1.5)
            path.reset()
            for (i in 0..320) {
                val u = i / 320.0 * PI * 12.0 + t * 2.0
                val x = (1.0 - r) * cos(u) + dd * cos((1.0 - r) / r * u)
                val y = (1.0 - r) * sin(u) - dd * sin((1.0 - r) / r * u)
                if (i == 0) path.moveTo(cx + x.toFloat() * scale, cy + y.toFloat() * scale)
                else path.lineTo(cx + x.toFloat() * scale, cy + y.toFloat() * scale)
            }
            strokePaint.color = pal.shaded(l * 2, 0.92); c.drawPath(path, strokePaint)
        }
    }

    private fun drawRadar(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val R = min(w, h) * 0.42f
        strokePaint.color = withAlpha(pal.primaryText, 0.32); strokePaint.strokeWidth = 1.4f
        for (k in 1..4) c.drawCircle(cx, cy, R * k * 0.25f, strokePaint)
        c.drawLine(cx - R, cy, cx + R, cy, strokePaint); c.drawLine(cx, cy - R, cx, cy + R, strokePaint)
        val sweep = ((t * 9.0) % (2.0 * PI) + 2.0 * PI) % (2.0 * PI)
        for (s in 0 until 18) {
            val a = sweep - s * 0.045; val f = 1.0 - s / 18.0
            strokePaint.color = withAlpha(pal.primaryText, f * 0.55); strokePaint.strokeWidth = if (s == 0) 2.5f else 4f
            c.drawLine(cx, cy, cx + cos(a).toFloat() * R, cy + sin(a).toFloat() * R, strokePaint)
        }
        val rng = RetroRng(0x2AD4_1996L)
        val blips = when (d) { StarDensity.LOW -> 5; StarDensity.NORMAL -> 9; StarDensity.HIGH -> 14 }
        repeat(blips) {
            val ba = rng.nextUnit() * 2.0 * PI; val br = R * (0.18 + rng.nextUnit() * 0.78).toFloat()
            var diff = sweep - ba; while (diff < 0) diff += 2.0 * PI
            fillPaint.color = withAlpha(pal.accent, max(0.08, 1.0 - diff / (2.0 * PI)))
            c.drawCircle(cx + cos(ba).toFloat() * br, cy + sin(ba).toFloat() * br, 5f, fillPaint)
        }
    }

    private fun drawBouncingClock(c: Canvas, w: Float, h: Float, t: Double, pal: DisplayPalette, text: String) {
        val label = text.uppercase()
        val unit = max(6f, min(w, h) * 0.018f)
        val boxW = (label.length * 6 - 1) * unit; val boxH = 7f * unit
        val x0 = (StarSimulation.triangleBounce(t * 2.2) * max(1f, w - boxW - 24f) + 12f).toFloat()
        val y0 = (StarSimulation.triangleBounce(t * 1.65 + 0.3) * max(1f, h - boxH - 24f) + 12f).toFloat()
        path.reset()
        for ((idx, ch) in label.withIndex()) {
            val rows = RetroFont5x7.glyphs[ch] ?: continue
            for ((r, bits) in rows.withIndex()) for (b in 0 until 5) {
                if (((bits ushr (4 - b)) and 1) == 1) {
                    val rx = x0 + (idx * 6 + b) * unit; val ry = y0 + r * unit
                    path.addRect(rx, ry, rx + unit * 0.85f, ry + unit * 0.85f, Path.Direction.CW)
                }
            }
        }
        fillPaint.color = pal.shaded(abs((t * 2.2 + t * 1.65).toInt()) % 6, 1.0)
        c.drawPath(path, fillPaint)
    }

    private fun drawRasterBars(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val count = when (d) { StarDensity.LOW -> 6; StarDensity.NORMAL -> 9; StarDensity.HIGH -> 12 }
        val barH = max(18f, h * 0.068f)
        val bars = (0 until count).map { i -> (h * 0.5f + sin(t * 9.0 + i * 0.55).toFloat() * h * 0.34f) to i }.sortedBy { it.first }
        for ((by, i) in bars) {
            val sh = barH / 7f
            for (s in 0 until 7) {
                val f = 1.0 - abs(s / 6.0 - 0.5) * 2.0
                fillPaint.color = pal.shaded(i % 6, 0.25 + f * 0.90)
                c.drawRect(0f, by - barH * 0.5f + s * sh, w, by - barH * 0.5f + (s + 1) * sh + 0.6f, fillPaint)
            }
        }
    }

    private fun drawRibbons(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val strands = when (d) { StarDensity.LOW -> 5; StarDensity.NORMAL -> 8; StarDensity.HIGH -> 12 }
        strokePaint.strokeWidth = 3f
        for (s in 0 until strands) {
            path.reset(); val ph = s * 0.36
            for (i in 0..48) {
                val u = i / 48.0
                val x = (u * w).toFloat()
                val y = (h * 0.5 + sin(u * 6.0 + t * 8.0 + ph) * h * 0.26 + cos(u * 3.0 - t * 5.0 + ph * 1.4) * h * 0.12).toFloat()
                if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
            }
            strokePaint.color = pal.shaded(s % 6, 0.92); c.drawPath(path, strokePaint)
        }
    }

    private fun drawSpiral(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val maxR = min(w, h) * 0.46f
        val dots = when (d) { StarDensity.LOW -> 160; StarDensity.NORMAL -> 280; StarDensity.HIGH -> 420 }
        for (i in 0 until dots) {
            val f = i.toDouble() / dots; val r = maxR * sqrt(f).toFloat()
            val a = i * 2.399963229728653 + t * 7.5
            fillPaint.color = pal.shaded(i % 6, 0.35 + (1.0 - f) * 0.7)
            c.drawCircle(cx + cos(a).toFloat() * r, cy + sin(a).toFloat() * r, (1.25 + (1.0 - f) * 2.75).toFloat(), fillPaint)
        }
    }

    private fun drawSwirl(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f + sin(t * 2.8).toFloat() * w * 0.08f
        val cy = h * 0.5f + cos(t * 2.3).toFloat() * h * 0.08f
        val maxR = hypot(w, h) * 0.52f
        val arms = when (d) { StarDensity.LOW -> 4; StarDensity.NORMAL -> 6; StarDensity.HIGH -> 9 }
        strokePaint.strokeWidth = 2.6f
        for (a in 0 until arms) {
            path.reset(); val base = a.toDouble() / arms * 2.0 * PI
            for (s in 0..60) {
                val f = s / 60.0; val ang = base + f * 5.2 - t * 9.0; val r = maxR * f.toFloat()
                if (s == 0) path.moveTo(cx + cos(ang).toFloat() * r, cy + sin(ang).toFloat() * r)
                else path.lineTo(cx + cos(ang).toFloat() * r, cy + sin(ang).toFloat() * r)
            }
            strokePaint.color = pal.shaded(a % 6, 0.9); c.drawPath(path, strokePaint)
        }
    }

    private fun drawWaves(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val rows = when (d) { StarDensity.LOW -> 10; StarDensity.NORMAL -> 16; StarDensity.HIGH -> 22 }
        strokePaint.strokeWidth = 2f
        for (r in 0 until rows) {
            val f = r.toDouble() / rows; val by = h * (0.20 + f * 0.72)
            path.reset()
            for (i in 0..48) {
                val u = i / 48.0; val env = sin(u * PI)
                val wave = sin(u * 12.0 + t * 12.0 + f * 4.0) * 28.0 + cos(u * 22.0 - t * 9.0 + f * 7.0) * 12.0
                val x = (u * w).toFloat(); val y = (by - wave * env * (0.5 + f * 0.7)).toFloat()
                if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
            }
            strokePaint.color = pal.ramp(0.25 + f * 0.75); c.drawPath(path, strokePaint)
        }
    }

    private fun drawCheckerboard(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val horizon = h * 0.44f
        fillPaint.color = pal.shaded(5, 0.14); c.drawRect(0f, 0f, w, horizon, fillPaint)
        val strips = when (d) { StarDensity.LOW -> 20; StarDensity.NORMAL -> 28; StarDensity.HIGH -> 38 }
        for (s in 0 until strips) {
            val f0 = s.toDouble() / strips; val f1 = (s + 1).toDouble() / strips
            val y0 = horizon + (h - horizon) * (f0 * f0).toFloat()
            val y1 = horizon + (h - horizon) * (f1 * f1).toFloat()
            val rowIdx = floor(1.0 / max(0.05, f0) + t * 18.0).toInt()
            val shade = 0.18 + f1 * 0.82
            for (col in -12..12) {
                path.reset()
                path.moveTo(w * 0.5f + (col * f0 * w * 0.18).toFloat(), y0)
                path.lineTo(w * 0.5f + ((col + 1) * f0 * w * 0.18).toFloat(), y0)
                path.lineTo(w * 0.5f + ((col + 1) * f1 * w * 0.18).toFloat(), y1)
                path.lineTo(w * 0.5f + (col * f1 * w * 0.18).toFloat(), y1)
                path.close()
                val light = ((rowIdx + col) and 1) == 0
                fillPaint.color = if (light) pal.shaded(0, shade) else pal.shaded(4, shade * 0.30)
                c.drawPath(path, fillPaint)
            }
        }
    }

    private fun drawGridFlight(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val horizon = h * 0.38f; val sr = min(w, h) * 0.16f
        fillPaint.color = withAlpha(pal.accent, 0.65); c.drawCircle(w * 0.5f, horizon + sr * 0.28f, sr, fillPaint)
        fillPaint.color = Color.BLACK; c.drawRect(0f, horizon, w, h, fillPaint)
        val rows = when (d) { StarDensity.LOW -> 10; StarDensity.NORMAL -> 14; StarDensity.HIGH -> 18 }
        val scroll = ((t * 14.0) % 1.0 + 1.0) % 1.0
        path.reset()
        for (r in 0 until rows) {
            val f = (r + scroll) / rows; val yb = horizon + (h - horizon) * (f * f).toFloat()
            for (col in 0..18) {
                val nx = (col / 18.0 - 0.5) * 2.4
                val x = w * 0.5f + (nx * f * w * 0.85).toFloat()
                val ridge = if (abs(nx) > 0.35) abs(sin(nx * 5.0 + floor(t * 14.0) * 0.4 + r * 0.6) * 24.0 * f) else 0.0
                if (col == 0) path.moveTo(x, yb - ridge.toFloat()) else path.lineTo(x, yb - ridge.toFloat())
            }
        }
        for (col in 0..18) {
            val nx = (col / 18.0 - 0.5) * 2.4
            path.moveTo(w * 0.5f + (nx * w * 0.06).toFloat(), horizon)
            path.lineTo(w * 0.5f + (nx * w * 0.88).toFloat(), h)
        }
        strokePaint.color = withAlpha(pal.primaryText, 0.85); strokePaint.strokeWidth = 1.5f; c.drawPath(path, strokePaint)
    }

    private fun drawStarburst(c: Canvas, w: Float, h: Float, t: Double, d: StarDensity, pal: DisplayPalette) {
        val cx = w * 0.5f; val cy = h * 0.5f; val maxR = hypot(w, h) * 0.56f
        val rays = when (d) { StarDensity.LOW -> 24; StarDensity.NORMAL -> 40; StarDensity.HIGH -> 60 }
        for (i in 0 until rays) {
            val a = i.toDouble() / rays * 2.0 * PI + t * 2.2
            val prog = (((t * 8.0 + i * 0.13) % 1.0) + 1.0) % 1.0
            val r0 = maxR * (prog * prog).toFloat()
            val r1 = maxR * (min(1.0, (prog + 0.18) * (prog + 0.18))).toFloat()
            strokePaint.color = pal.shaded(i % 6, 0.4 + prog * 0.7)
            strokePaint.strokeWidth = (1.5 + prog * 3.5).toFloat()
            c.drawLine(cx + cos(a).toFloat() * r0, cy + sin(a).toFloat() * r0, cx + cos(a).toFloat() * r1, cy + sin(a).toFloat() * r1, strokePaint)
        }
    }
}
