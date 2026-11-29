# Starfield TV

A native **tvOS and macOS** retro screensaver inspired by classic 1990s CRT screensavers, featuring **Starfield**, **Warp Drive**, **Flying Apples**, and **Mystify** modes with **EGA Classic**, **Amber CRT**, **Green CRT**, and **Mono White** palettes, optional CRT scanlines, an OLED-safe corner clock, and automatic effect cycling.

## Run

Open `StarfieldTV.xcodeproj` in Xcode, choose **My Mac**, an Apple TV simulator, or a paired Apple TV, then build and run. Targets **tvOS 17+** and **macOS 14+**.

The app opens with the pixel-art “Starfield TV” title over the live screensaver, fading out after 3.5 seconds (or immediately on input). While running unpaused in the foreground, it keeps your display awake (hiding the cursor automatically on macOS) and persists all display settings across launches.

## Controls (Siri Remote & Mac Keyboard)

- **Select / Click / Return**: open the side-docked live-preview Setup inspector
- **Swipe Left & Right / Left & Right Arrows**: cycle effects (`Starfield`, `Warp Drive`, `Flying Apples`, `Mystify`), or step the focused setting in Setup
- **Swipe Up & Down / Up & Down Arrows**: adjust travel speed (`0.5×`, `1.0×`, `1.5×`, `2.0×`), or navigate rows in Setup
- **Play & Pause / Spacebar**: freeze or resume motion smoothly without jumping
- **Menu / Escape**: revert and close Setup (or exit to the Apple TV Home Screen when idle)
