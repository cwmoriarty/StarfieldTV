package com.cwm.starfieldtv

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.focusable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.math.abs

private enum class SetupItem {
    PACK, EFFECT, PALETTE, SPEED, DENSITY, SCANLINES, CLOCK, AUTO_CYCLE, MOTION, DONE, CANCEL, RESET;

    companion object {
        val settingRows = listOf(PACK, EFFECT, PALETTE, SPEED, DENSITY, SCANLINES, CLOCK, AUTO_CYCLE, MOTION)
        val footerItems = listOf(DONE, CANCEL, RESET)
    }
}

@Composable
fun StarfieldScreen(
    initialSettings: SettingsSnapshot,
    onSettingsChanged: (SettingsSnapshot) -> Unit,
    onKeepScreenOnChanged: (Boolean) -> Unit
) {
    val context = LocalContext.current
    val reduceMotion = remember { isSystemReduceMotionEnabled(context) }

    var settings by remember { mutableStateOf(initialSettings) }
    var savedBeforeSetup by remember { mutableStateOf(initialSettings) }
    var showIntro by remember { mutableStateOf(true) }
    var showControls by remember { mutableStateOf(false) }
    var focusedItem by remember { mutableStateOf(SetupItem.EFFECT) }
    var hudMessage by remember { mutableStateOf<String?>(null) }
    var hudToken by remember { mutableIntStateOf(0) }
    val rootFocusRequester = remember { FocusRequester() }
    val currentSettings by rememberUpdatedState(settings)

    LaunchedEffect(Unit) {
        rootFocusRequester.requestFocus()
    }

    fun updateSettings(transform: (SettingsSnapshot) -> SettingsSnapshot) {
        val updated = transform(settings)
        settings = updated
        onSettingsChanged(updated)
    }

    fun showHud(message: String) {
        hudToken += 1
        hudMessage = message
    }

    fun openSetup() {
        showIntro = false
        hudMessage = null
        savedBeforeSetup = settings
        focusedItem = SetupItem.EFFECT
        showControls = true
    }

    fun acceptSetup() {
        showControls = false
    }

    fun cancelSetup() {
        settings = savedBeforeSetup
        onSettingsChanged(savedBeforeSetup)
        showControls = false
    }

    fun resetDefaults() {
        val defaults = SettingsSnapshot()
        settings = defaults
        onSettingsChanged(defaults)
    }

    fun stepSetting(item: SetupItem, delta: Int) {
        when (item) {
            SetupItem.PACK -> updateSettings {
                val nextPack = it.pack.stepped(delta)
                val nextMode = if (nextPack != ScreensaverPack.ALL && it.mode.pack != nextPack) nextPack.modes.first() else it.mode
                it.copy(pack = nextPack, mode = nextMode)
            }
            SetupItem.EFFECT -> updateSettings { it.copy(mode = it.mode.stepped(delta, it.pack)) }
            SetupItem.PALETTE -> updateSettings { it.copy(palette = it.palette.stepped(delta)) }
            SetupItem.SPEED -> updateSettings { it.copy(speed = it.speed.stepped(delta, wrap = true)) }
            SetupItem.DENSITY -> updateSettings { it.copy(density = it.density.stepped(delta)) }
            SetupItem.SCANLINES -> updateSettings { it.copy(scanlines = !it.scanlines) }
            SetupItem.CLOCK -> updateSettings { it.copy(clockFormat = it.clockFormat.stepped(delta)) }
            SetupItem.AUTO_CYCLE -> updateSettings { it.copy(autoCycle = it.autoCycle.stepped(delta)) }
            SetupItem.MOTION -> updateSettings { it.copy(paused = !it.paused) }
            else -> Unit
        }
    }

    LaunchedEffect(settings.paused) {
        onKeepScreenOnChanged(!settings.paused)
    }

    LaunchedEffect(showIntro) {
        if (showIntro) {
            delay(3500L)
            showIntro = false
        }
    }

    LaunchedEffect(hudToken) {
        if (hudMessage != null) {
            delay(1600L)
            hudMessage = null
        }
    }

    LaunchedEffect(settings.autoCycle, settings.paused, showControls) {
        val intervalSec = settings.autoCycle.seconds ?: return@LaunchedEffect
        if (settings.paused || showControls) return@LaunchedEffect
        while (true) {
            delay(intervalSec * 1000L)
            updateSettings { it.copy(mode = it.mode.stepped(1, it.pack)) }
        }
    }

    var dragX by remember { mutableFloatStateOf(0f) }
    var dragY by remember { mutableFloatStateOf(0f) }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
            .focusRequester(rootFocusRequester)
            .focusable()
            .onPreviewKeyEvent { event ->
                if (event.type != KeyEventType.KeyDown) return@onPreviewKeyEvent false
                when (event.key) {
                    Key.Back, Key.Escape -> {
                        if (showControls) {
                            cancelSetup()
                            true
                        } else {
                            false
                        }
                    }

                    Key.MediaPlayPause, Key.Spacebar -> {
                        showIntro = false
                        val nextPaused = !settings.paused
                        updateSettings { it.copy(paused = nextPaused) }
                        if (!showControls) showHud(if (nextPaused) "Paused" else "Resumed")
                        true
                    }

                    Key.DirectionLeft -> {
                        if (showControls) {
                            when (focusedItem) {
                                SetupItem.CANCEL -> focusedItem = SetupItem.DONE
                                SetupItem.RESET -> focusedItem = SetupItem.CANCEL
                                SetupItem.DONE -> Unit
                                else -> stepSetting(focusedItem, -1)
                            }
                        } else {
                            showIntro = false
                            val nextMode = settings.mode.stepped(-1, settings.pack)
                            updateSettings { it.copy(mode = nextMode) }
                            showHud(nextMode.label)
                        }
                        true
                    }

                    Key.DirectionRight -> {
                        if (showControls) {
                            when (focusedItem) {
                                SetupItem.DONE -> focusedItem = SetupItem.CANCEL
                                SetupItem.CANCEL -> focusedItem = SetupItem.RESET
                                SetupItem.RESET -> Unit
                                else -> stepSetting(focusedItem, 1)
                            }
                        } else {
                            showIntro = false
                            val nextMode = settings.mode.stepped(1, settings.pack)
                            updateSettings { it.copy(mode = nextMode) }
                            showHud(nextMode.label)
                        }
                        true
                    }

                    Key.DirectionUp -> {
                        if (showControls) {
                            focusedItem = when (focusedItem) {
                                in SetupItem.footerItems -> SetupItem.settingRows.last()
                                else -> {
                                    val idx = SetupItem.settingRows.indexOf(focusedItem)
                                    SetupItem.settingRows[(idx - 1).coerceAtLeast(0)]
                                }
                            }
                        } else {
                            showIntro = false
                            val nextSpeed = settings.speed.stepped(1, wrap = false)
                            updateSettings { it.copy(speed = nextSpeed) }
                            showHud("Speed ${nextSpeed.label}")
                        }
                        true
                    }

                    Key.DirectionDown -> {
                        if (showControls) {
                            focusedItem = when (focusedItem) {
                                in SetupItem.footerItems -> focusedItem
                                SetupItem.settingRows.last() -> SetupItem.DONE // Focus-safe: Down never lands on Reset
                                else -> {
                                    val idx = SetupItem.settingRows.indexOf(focusedItem)
                                    SetupItem.settingRows[idx + 1]
                                }
                            }
                        } else {
                            showIntro = false
                            val nextSpeed = settings.speed.stepped(-1, wrap = false)
                            updateSettings { it.copy(speed = nextSpeed) }
                            showHud("Speed ${nextSpeed.label}")
                        }
                        true
                    }

                    Key.DirectionCenter, Key.Enter, Key.NumPadEnter, Key.S -> {
                        if (showControls) {
                            when (focusedItem) {
                                SetupItem.DONE -> acceptSetup()
                                SetupItem.CANCEL -> cancelSetup()
                                SetupItem.RESET -> resetDefaults()
                                else -> stepSetting(focusedItem, 1)
                            }
                        } else {
                            openSetup()
                        }
                        true
                    }

                    else -> false
                }
            }
            .pointerInput(showControls) {
                detectTapGestures(
                    onTap = {
                        if (showControls) {
                            acceptSetup()
                        } else {
                            openSetup()
                        }
                    },
                    onDoubleTap = {
                        if (!showControls) {
                            showIntro = false
                            val nextPaused = !currentSettings.paused
                            updateSettings { it.copy(paused = nextPaused) }
                            showHud(if (nextPaused) "Paused" else "Resumed")
                        }
                    }
                )
            }
            .pointerInput(showControls) {
                detectDragGestures(
                    onDragStart = {
                        dragX = 0f
                        dragY = 0f
                    },
                    onDragEnd = {
                        if (showControls) return@detectDragGestures
                        val threshold = 80f
                        if (abs(dragX) > abs(dragY) && abs(dragX) > threshold) {
                            showIntro = false
                            val delta = if (dragX > 0) -1 else 1
                            val nextMode = currentSettings.mode.stepped(delta, currentSettings.pack)
                            updateSettings { it.copy(mode = nextMode) }
                            showHud(nextMode.label)
                        } else if (abs(dragY) > threshold) {
                            showIntro = false
                            val delta = if (dragY < 0) 1 else -1
                            val nextSpeed = currentSettings.speed.stepped(delta, wrap = false)
                            updateSettings { it.copy(speed = nextSpeed) }
                            showHud("Speed ${nextSpeed.label}")
                        }
                    },
                    onDrag = { _, dragAmount ->
                        dragX += dragAmount.x
                        dragY += dragAmount.y
                    }
                )
            }
    ) {
        StarfieldCanvas(
            speed = settings.speed,
            paused = settings.paused,
            reduceMotion = reduceMotion,
            mode = settings.mode,
            density = settings.density,
            palette = settings.palette,
            scanlines = settings.scanlines,
            clockFormat = settings.clockFormat
        )

        RetroClockOverlay(
            format = settings.clockFormat,
            palette = settings.palette
        )

        AnimatedVisibility(
            visible = showIntro && !showControls,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier.align(Alignment.Center)
        ) {
            IntroOverlay(palette = settings.palette)
        }

        AnimatedVisibility(
            visible = hudMessage != null && !showControls,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier
                .align(Alignment.TopStart)
                .padding(28.dp)
        ) {
            hudMessage?.let { text ->
                Text(
                    text = text,
                    fontFamily = FontFamily.Monospace,
                    fontWeight = FontWeight.Bold,
                    fontSize = 18.sp,
                    color = Color(settings.palette.primaryText),
                    modifier = Modifier
                        .background(Color.Black.copy(alpha = 0.85f))
                        .border(2.dp, Color(settings.palette.borderOuter))
                        .padding(horizontal = 14.dp, vertical = 8.dp)
                )
            }
        }

        AnimatedVisibility(
            visible = showControls,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier
                .align(Alignment.CenterStart)
                .padding(24.dp)
        ) {
            SetupPanel(
                settings = settings,
                focusedItem = focusedItem,
                onFocusChange = { focusedItem = it },
                onStep = { item, delta ->
                    focusedItem = item
                    stepSetting(item, delta)
                },
                onDone = ::acceptSetup,
                onCancel = ::cancelSetup,
                onReset = ::resetDefaults
            )
        }
    }
}

@Composable
private fun IntroOverlay(palette: DisplayPalette) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier
            .background(Color.Black.copy(alpha = 0.78f))
            .border(2.dp, Color(palette.borderOuter))
            .padding(horizontal = 28.dp, vertical = 20.dp)
    ) {
        Text(
            text = "STARFIELD TV",
            fontFamily = FontFamily.Monospace,
            fontWeight = FontWeight.Bold,
            fontSize = 30.sp,
            letterSpacing = 4.sp,
            color = Color(palette.primaryText),
            textAlign = TextAlign.Center
        )
        Spacer(modifier = Modifier.height(10.dp))
        Text(
            text = "Swipe / D-Pad to switch  ·  Tap / Select for Setup",
            fontFamily = FontFamily.Monospace,
            fontSize = 13.sp,
            color = Color(palette.secondaryText),
            textAlign = TextAlign.Center
        )
    }
}

@Composable
private fun SetupPanel(
    settings: SettingsSnapshot,
    focusedItem: SetupItem,
    onFocusChange: (SetupItem) -> Unit,
    onStep: (SetupItem, Int) -> Unit,
    onDone: () -> Unit,
    onCancel: () -> Unit,
    onReset: () -> Unit
) {
    val palette = settings.palette
    val shadowColor = Color(palette.borderInner).copy(alpha = 0.75f)

    Box(
        modifier = Modifier
            .widthIn(min = 290.dp, max = 380.dp)
            .clickable(
                indication = null,
                interactionSource = remember { MutableInteractionSource() },
                onClick = {} // Consume taps inside panel so canvas doesn't close it
            )
            .drawBehind {
                // Non-overlapping DOS right & bottom shadow strips
                val strip = 8.dp.toPx()
                drawRect(
                    color = shadowColor,
                    topLeft = Offset(size.width, strip),
                    size = Size(strip, size.height)
                )
                drawRect(
                    color = shadowColor,
                    topLeft = Offset(strip, size.height),
                    size = Size(size.width - strip, strip)
                )
            }
            .background(Color.Black.copy(alpha = 0.92f))
            .border(2.dp, Color(palette.borderOuter))
            .padding(5.dp)
            .border(2.dp, Color(palette.borderInner))
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(Color(palette.titleBarBackground))
                    .padding(horizontal = 14.dp, vertical = 10.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "STARFIELD.EXE",
                    fontFamily = FontFamily.Monospace,
                    fontWeight = FontWeight.Bold,
                    fontSize = 15.sp,
                    color = Color(palette.titleBarText)
                )
                Text(
                    text = "Setup",
                    fontFamily = FontFamily.Monospace,
                    fontSize = 13.sp,
                    color = Color(palette.titleBarText).copy(alpha = 0.85f)
                )
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(2.dp)
                    .background(Color(palette.borderOuter))
            )

            Column(
                modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                SetupRow("Pack", settings.pack.label, SetupItem.PACK, focusedItem, palette, onStep)
                SetupRow("Effect", settings.mode.label, SetupItem.EFFECT, focusedItem, palette, onStep)
                SetupRow("Palette", settings.palette.label, SetupItem.PALETTE, focusedItem, palette, onStep)
                SetupRow("Speed", settings.speed.label, SetupItem.SPEED, focusedItem, palette, onStep)
                SetupRow("Density", settings.density.label, SetupItem.DENSITY, focusedItem, palette, onStep)
                SetupRow("Scanlines", if (settings.scanlines) "On" else "Off", SetupItem.SCANLINES, focusedItem, palette, onStep)
                SetupRow("Clock", settings.clockFormat.label, SetupItem.CLOCK, focusedItem, palette, onStep)
                SetupRow("Auto-Cycle", settings.autoCycle.label, SetupItem.AUTO_CYCLE, focusedItem, palette, onStep)
                SetupRow("Motion", if (settings.paused) "Paused" else "Running", SetupItem.MOTION, focusedItem, palette, onStep)
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 12.dp)
                    .height(2.dp)
                    .background(Color(palette.borderInner))
            )

            Column(
                modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text(
                    text = "◀▶ or Tap to adjust  ·  Back to revert",
                    fontFamily = FontFamily.Monospace,
                    fontSize = 11.sp,
                    color = Color(palette.secondaryText)
                )

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    FooterActionButton(
                        title = "Done",
                        isFocused = focusedItem == SetupItem.DONE,
                        isDefault = true,
                        palette = palette,
                        onClick = {
                            onFocusChange(SetupItem.DONE)
                            onDone()
                        },
                        modifier = Modifier.weight(1f)
                    )
                    FooterActionButton(
                        title = "Cancel",
                        isFocused = focusedItem == SetupItem.CANCEL,
                        isDefault = false,
                        palette = palette,
                        onClick = {
                            onFocusChange(SetupItem.CANCEL)
                            onCancel()
                        },
                        modifier = Modifier.weight(1f)
                    )
                    FooterActionButton(
                        title = "Reset",
                        isFocused = focusedItem == SetupItem.RESET,
                        isDefault = false,
                        palette = palette,
                        onClick = {
                            onFocusChange(SetupItem.RESET)
                            onReset()
                        },
                        modifier = Modifier.weight(1f)
                    )
                }
            }
        }
    }
}

@Composable
private fun SetupRow(
    label: String,
    value: String,
    item: SetupItem,
    focusedItem: SetupItem,
    palette: DisplayPalette,
    onStep: (SetupItem, Int) -> Unit
) {
    val isFocused = focusedItem == item
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(if (isFocused) Color(palette.focusBackground) else Color.Transparent)
            .then(
                if (isFocused) Modifier.border(1.dp, Color(palette.borderOuter)) else Modifier
            )
            .clickable(role = Role.Button) { onStep(item, 1) }
            .padding(horizontal = 10.dp, vertical = 8.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = label,
            fontFamily = FontFamily.Monospace,
            fontSize = 14.sp,
            color = Color(if (isFocused) palette.focusText else palette.primaryText)
        )
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                text = if (isFocused) "◀ " else "  ",
                fontFamily = FontFamily.Monospace,
                fontSize = 12.sp,
                color = Color(if (isFocused) palette.focusText else palette.primaryText)
            )
            Text(
                text = value,
                fontFamily = FontFamily.Monospace,
                fontWeight = FontWeight.SemiBold,
                fontSize = 14.sp,
                color = Color(if (isFocused) palette.focusText else palette.accent)
            )
            Text(
                text = if (isFocused) " ▶" else "  ",
                fontFamily = FontFamily.Monospace,
                fontSize = 12.sp,
                color = Color(if (isFocused) palette.focusText else palette.primaryText)
            )
        }
    }
}

@Composable
private fun FooterActionButton(
    title: String,
    isFocused: Boolean,
    isDefault: Boolean,
    palette: DisplayPalette,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val borderColor = when {
        isFocused -> Color(palette.borderOuter)
        isDefault -> Color(palette.borderOuter).copy(alpha = 0.85f)
        else -> Color(palette.borderInner)
    }
    Box(
        contentAlignment = Alignment.Center,
        modifier = modifier
            .background(if (isFocused) Color(palette.focusBackground) else Color.Transparent)
            .border(if (isFocused || isDefault) 2.dp else 1.dp, borderColor)
            .clickable(role = Role.Button, onClick = onClick)
            .padding(vertical = 8.dp, horizontal = 6.dp)
    ) {
        Text(
            text = title,
            fontFamily = FontFamily.Monospace,
            fontWeight = if (isDefault || isFocused) FontWeight.Bold else FontWeight.Medium,
            fontSize = 13.sp,
            color = Color(if (isFocused) palette.focusText else if (isDefault) palette.accent else palette.primaryText)
        )
    }
}
