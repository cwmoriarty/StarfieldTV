package com.cwm.starfieldtv

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.hypot

class StarfieldModelTest {

    @Test
    fun starRadialClearanceAndDepthRange() {
        val allSets = listOf(
            StarSimulation.stars,
            StarSimulation.applesLow,
            StarSimulation.applesNormal,
            StarSimulation.applesHigh
        )
        for (set in allSets) {
            assertTrue(set.isNotEmpty())
            var prevZ0 = -1.0
            for (star in set) {
                assertTrue("Expected radial clearance >= 0.09", hypot(star.x, star.y) >= 0.09)
                assertTrue("Expected z0 in [0, 1)", star.z0 >= 0.0 && star.z0 < 1.0)
                assertTrue("Expected z0 sorted ascending", star.z0 >= prevZ0)
                prevZ0 = star.z0
            }
        }
    }

    @Test
    fun binarySearchDepthSplitMatchesLinearSearch() {
        val items = StarSimulation.applesHigh
        for (step in 0..20) {
            val progress = step / 20.0
            val binary = StarSimulation.depthSplitIndex(items, progress)
            val linear = items.indexOfFirst { it.z0 + progress >= 1.0 }.let { if (it == -1) items.size else it }
            assertEquals("Mismatch at progress=$progress", linear, binary)
        }
    }

    @Test
    fun clockPauseResumeZeroJumpAndVelocitySmoothing() {
        val clock = StarfieldClock()
        val t0 = clock.advance(10.0, targetSpeed = 1.0, reduceMotion = false, paused = false)
        assertEquals(0.0, t0.elapsed, 1e-9)

        val t1 = clock.advance(10.05, targetSpeed = 1.0, reduceMotion = false, paused = false)
        assertTrue(t1.elapsed > 0.0)

        // Pause for 5 seconds -> elapsed must not jump
        val pausedTick = clock.advance(15.05, targetSpeed = 1.0, reduceMotion = false, paused = true)
        assertEquals(t1.elapsed, pausedTick.elapsed, 1e-9)

        // Resume at 2.0x -> velocity ramps smoothly instead of snapping to 2.0 immediately
        val resumed = clock.advance(15.07, targetSpeed = 2.0, reduceMotion = false, paused = false)
        assertTrue(resumed.activeSpeed > 1.0 && resumed.activeSpeed < 2.0)
        assertTrue(resumed.elapsed - t1.elapsed < 0.02)
    }

    @Test
    fun reduceMotionCapsTargetSpeed() {
        val clock = StarfieldClock()
        val tick = clock.advance(1.0, targetSpeed = 2.0, reduceMotion = true, paused = false)
        assertEquals(0.35, tick.activeSpeed, 1e-6)
    }

    @Test
    fun modeAndPaletteCyclicStepping() {
        assertEquals(59, ScreensaverMode.entries.size)
        assertEquals(4, ScreensaverPack.CORE.modes.size)
        assertEquals(5, ScreensaverPack.WIN95_GL.modes.size)
        assertEquals(50, ScreensaverPack.CLASSICS.modes.size)

        assertEquals(ScreensaverMode.WARP_DRIVE, ScreensaverMode.STARFIELD.stepped(1, ScreensaverPack.CORE))
        assertEquals(ScreensaverMode.MYSTIFY, ScreensaverMode.STARFIELD.stepped(-1, ScreensaverPack.CORE))
        assertEquals(ScreensaverMode.TV_STATIC, ScreensaverMode.STARFIELD.stepped(-1))
        assertEquals(ScreensaverMode.STARFIELD, ScreensaverMode.TV_STATIC.stepped(1))
        assertEquals(DisplayPalette.AMBER, DisplayPalette.EGA.stepped(1))
        assertEquals(DisplayPalette.MONO, DisplayPalette.EGA.stepped(-1))
    }

    @Test
    fun speedClampedVsWrappedStepping() {
        assertEquals(StarSpeed.SLOW, StarSpeed.SLOW.stepped(-1, wrap = false))
        assertEquals(StarSpeed.HYPER, StarSpeed.HYPER.stepped(1, wrap = false))
        assertEquals(StarSpeed.HYPER, StarSpeed.SLOW.stepped(-1, wrap = true))
        assertEquals(StarSpeed.SLOW, StarSpeed.HYPER.stepped(1, wrap = true))
    }

    @Test
    fun triangleBounceStaysWithinUnitBounds() {
        val samples = listOf(-10.3, -1.5, -0.1, 0.0, 0.5, 1.0, 1.75, 2.0, 13.42)
        for (v in samples) {
            val b = StarSimulation.triangleBounce(v)
            assertTrue("Expected $b in [0, 1]", b in 0.0..1.0)
        }
    }

    @Test
    fun oledClockPlacementCyclesAllFourCorners() {
        val corners = (0 until 4).map { slot ->
            ClockFormat.oledSafePlacement(slot * 3L * 60_000L).corner
        }.toSet()
        assertEquals(4, corners.size)
        assertEquals("12:05 AM", ClockFormat.TWELVE_HOUR.formatted(0, 5))
        assertEquals("1:30 PM", ClockFormat.TWELVE_HOUR.formatted(13, 30))
        assertEquals("00:05", ClockFormat.TWENTY_FOUR_HOUR.formatted(0, 5))
        assertEquals("13:30", ClockFormat.TWENTY_FOUR_HOUR.formatted(13, 30))
    }
}
