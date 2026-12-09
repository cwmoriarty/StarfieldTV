# StarfieldTV — Google Play Console Submission Pack

Copy-paste values for creating and publishing **`com.cwm.starfieldtv`** (`1.0.0`, `versionCode 1`) in [Google Play Console](https://play.google.com/console).

---

## 1. Main Store Listing

- **App name** *(23 / 30 chars)*:
  `StarfieldTV Screensaver`
- **Short description** *(67 / 80 chars)*:
  `Classic 1990s CRT screensavers for Android TV, phones, and tablets.`
- **Full description** *(plain text, 1,148 / 4,000 chars)*:

```text
Bring classic 1990s CRT screensavers back to your Android TV, Google TV, phone, or tablet.

StarfieldTV renders four real-time retro effects on pure #000000 black at smooth 60–120 fps, with an authentic side-docked DOS setup panel and zero ads or tracking.

Effects
• Starfield — four-tier depth stars emerging smoothly from deep space
• Warp Drive — velocity-scaled radial hyperspace streaks
• Flying Apples — nearest-neighbor 4-quadrant pixel art sprites
• Mystify — bouncing polygons with three-tier phosphor trails

Palettes & Display Options
• EGA Classic, Amber CRT, Green CRT, and Mono White palettes
• Optional hardware-tiled CRT scanlines
• Adjustable speed (0.5× to 2.0×), density (Low, Normal, High), and auto-cycle (1, 5, or 15 min)
• OLED-safe corner clock (12-hour or 24-hour) that rotates corners every 3 minutes with subtle pixel shifts
• Respects system Reduce Motion / Animator Duration Scale

Built for Living Rooms & System Screensaver
• Works as both a standalone app and an official Android / Google TV system screen saver (Settings → Display / System → Screen saver → StarfieldTV)
• Full TV remote D-pad and touch gesture support
• Runs completely offline with zero analytics, accounts, or ads
```

- **App category**: `Personalization` *(or `Entertainment`)*
- **Tags**: `Screensaver`, `Retro`, `Android TV`
- **Developer contact email**: `cwm@cwmoriarty.com`
- **Website**: `https://starfieldtv.cwmoriarty.com/`
- **Privacy Policy URL**: `https://starfieldtv.cwmoriarty.com/privacy.html`

---

## 2. Store Graphics (All Ready in `android/play-assets/`)

| Play Console Slot | File | Exact Size |
| :--- | :--- | :--- |
| App icon | `play_icon_512.png` | `512 × 512` |
| Feature graphic | `play_feature_1024x500.png` | `1024 × 500` |
| Android TV banner | `play_tv_banner_1280x720.png` | `1280 × 720` |
| Android TV screenshots (4) | `screenshots-tv/tv_01..04_*.png` | `1920 × 1080` |
| Phone screenshots (3) | `screenshots-phone/phone_01..03_*.png` | `1080 × 1920` |
| 7-inch & 10-inch Tablet screenshots (2) | `screenshots-tablet/tablet_01..02_*.png` | `2560 × 1600` |

---

## 3. Release Notes (`1.0.0`, `versionCode 1`)

```xml
<en-US>
Initial release of StarfieldTV for Android TV, Google TV, phones, and tablets:
• Four classic CRT effects: Starfield, Warp Drive, Flying Apples, and Mystify
• Four phosphor palettes (EGA Classic, Amber, Green, Mono White) and CRT scanlines
• OLED-safe rotating corner clock and live-preview STARFIELD.EXE Setup panel
• Built-in Android system screensaver (DreamService) support
</en-US>
```

---

## 4. App Content & Compliance Answers

| Play Console Section | Answer |
| :--- | :--- |
| **Privacy Policy** | `https://starfieldtv.cwmoriarty.com/privacy.html` |
| **App Access** | All functionality is available without special access |
| **Ads** | No, my app does not contain ads |
| **Content Rating (IARC)** | Utility / Personalization → No violence, fear, sexuality, language, controlled substances, gambling, user interaction, or location sharing → **Everyone / PEGI 3** |
| **Target Audience** | **18 and over** *(or 13+)* — not designed specifically for children |
| **Data Safety** | **No** — app does not collect or share any user data |
| **Advertising ID** | **No** |
| **Government / Financial / Health / News Apps** | **No** to all |
| **Form Factors** | Add **Android TV** under *Release → Setup → Form factors* |
| **Play App Signing** | Opt in to Google Play App Signing when uploading `app-release.aab` |
