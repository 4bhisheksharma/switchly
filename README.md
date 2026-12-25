<div align="center">

<img src="assets/logo/logo_white.png" alt="Switchly Logo" width="84" />

# Switchly

**Your personal Android Quick Settings toolbox — everything you need, one swipe away.**

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Android%2010%2B%20(API%2029%2B)-34D399.svg)](android/app/build.gradle.kts)
[![Release](https://img.shields.io/github/v/release/4bhisheksharma/switchly?color=7B83FF)](https://github.com/4bhisheksharma/switchly/releases/latest)

[Promo](#promo-video) · [Screenshots](#screenshots) · [Features](#features) · [Installation](#installation) · [Permissions](#permissions--privacy) · [Build](#building-from-source)

<img src="docs/play_store_assets/feature_graphic.png" alt="A keyboard of Switchly tools around a wide red key that reads: Every switch your phone forgot." width="100%" />

</div>

---

## Promo Video

<div align="center">

<img src="assets/promo/switchly-promo.gif" alt="Highlights from the Switchly promo reel: Payment QR, Nepali Date, Notification Vault, Public Mode and all 23 tiles" width="320" />

[Download the full reel with sound (27s, 22 MB MP4)](https://github.com/4bhisheksharma/switchly/raw/main/assets/promo/switchly-reel.mp4)

*Payment QR, Data Pack, Nepali Date, Notification Vault, Public Mode and the rest of Switchly's tiles, shown as the switches they are. The clicks you hear are the app's own sound effects.*

</div>

---

## Screenshots

<p align="center">
<img src="docs/play_store_assets/screenshot_1_home.jpg" alt="Switchly home screen among keyboard keys and a red rocker switch. Headline: Every switch your phone forgot." width="24%"
/><img src="docs/play_store_assets/screenshot_2_quick_settings.jpg" alt="Switchly tiles lifting off the Quick Settings panel. Headline: Swipe down. Tap. Done." width="24%"
/><img src="docs/play_store_assets/screenshot_3_payment_qr.jpg" alt="Payment QR full screen beside a tea shop bill. Headline: Show your QR in one tap." width="24%"
/><img src="docs/play_store_assets/screenshot_4_data_pack.jpg" alt="Data pack screen behind a large gauge reading 6.4 GB. Headline: Know what's left. Before it runs out." width="24%"
/>
<br />
<img src="docs/play_store_assets/screenshot_5_nepali_date.jpg" alt="Nepali date screen and a tear-off calendar showing 12 Poush 2083. Headline in Nepali: What is the date today?" width="24%"
/><img src="docs/play_store_assets/screenshot_6_notification_vault.jpg" alt="Dismissed alerts kept in a drawer beside Notification Vault. Headline: Swiped it away? It's still here." width="24%"
/><img src="docs/play_store_assets/screenshot_7_public_mode.jpg" alt="Public Mode exit PIN screen with a red guest badge. Headline: Lend your phone, not your life." width="24%"
/><img src="docs/play_store_assets/screenshot_8_volume.jpg" alt="Volume Control screen above a desk of five faders. Headline: Every volume on one desk." width="24%"
/>
</p>

| Home | Quick Settings | Payment QR | Data Pack |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/01_home.jpg" alt="Home screen" width="200" /> | <img src="docs/screenshots/03_quick_settings.jpg" alt="Quick Settings tiles" width="200" /> | <img src="docs/screenshots/05_payment_qr.jpg" alt="Saved payment QR codes" width="200" /> | <img src="docs/screenshots/07_data_pack.jpg" alt="Data pack and balance" width="200" /> |

| Nepali Calendar | Reminders | Quick Texts | Private DNS |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/08_nepali_calendar.jpg" alt="Nepali Patro calendar" width="200" /> | <img src="docs/screenshots/13_reminders.jpg" alt="Reminders" width="200" /> | <img src="docs/screenshots/14_quick_texts.jpg" alt="Quick texts" width="200" /> | <img src="docs/screenshots/15_private_dns.jpg" alt="Private DNS providers" width="200" /> |

All 16 app screens are in [docs/screenshots](docs/screenshots).

---

## Features

Switchly pairs an organized companion app (`Home`, `Calendar`, `Pay QR`, `Reminders`, `Settings` tabs with search and category filters) with **23 native Android Quick Settings tiles** and **6 Home Screen widgets**.

### Network & Connectivity

| Tool | Description | Elevated Setup |
| :--- | :--- | :--- |
| **Private DNS** | Toggle and switch Android Private DNS settings directly from Quick Settings | `WRITE_SECURE_SETTINGS` |
| **Data Pack** | Track NTC, Ncell, or custom data packs with remaining data, daily budget, low-data/expiry alerts, operator balance correction, and per-app mobile usage | Optional (`PACKAGE_USAGE_STATS`) |
| **Balance** | One-tap USSD balance check (presets including `*400#` Nepal Telecom and `*101#` Ncell) with support for syncing balance replies to Data Pack | `CALL_PHONE` |

### Display & Capture

| Tool | Description | Elevated Setup |
| :--- | :--- | :--- |
| **Take Screenshot** | Capture screenshots right from Quick Settings with automatic notification shade dismissal (reads zero screen content) | Accessibility Service |
| **Grayscale** | Switch your display between color and monochrome mode in one tap | `WRITE_SECURE_SETTINGS` |
| **Animation Speed** | Adjust system animation scales without opening Developer Options | `WRITE_SECURE_SETTINGS` |
| **Font Size** | Resize system text scaling quickly from the shade or companion screen | — |

### Power & Developer

| Tool | Description | Elevated Setup |
| :--- | :--- | :--- |
| **Caffeine** | Keep your screen awake on demand via a foreground service | Foreground Service |
| **Battery** | Quick access to battery state and power controls | — |
| **Wireless Debugging** | Toggle Android Wireless Debugging straight from Quick Settings | `WRITE_SECURE_SETTINGS` |

### Everyday, Privacy & Productivity

| Tool | Description | Elevated Setup |
| :--- | :--- | :--- |
| **Nepali Date & Patro** | Live Bikram Sambat (BS) date in Quick Settings plus a full Patro calendar view | — |
| **Payment QR** | Keep your payment QR codes ready and launch them full-screen from a tile or tab | — |
| **Scan QR** | Built-in QR scanner accessible directly from Quick Settings | `CAMERA` |
| **Quick Texts** | Store and pull up frequently used text snippets from the shade | — |
| **Volume Control** | Adjust device volume levels cleanly via tile or dedicated view | `MODIFY_AUDIO_SETTINGS` |
| **Reminders** | Local reminders scheduled with exact alarms and preserved across device reboots | `SCHEDULE_EXACT_ALARM` |
| **Notification Vault** | Archive incoming notifications offline in a local SQLite database (`notification_vault.db`, excluded from backups) | Notification Listener |
| **Public Mode** | Distraction and privacy lockdown using app overlay, DND control, and usage monitoring | Overlay, DND & Usage Access |
| **App Screen Time (Tiles 1–4)** | Pin up to 4 configurable Quick Settings tiles showing per-app screen time | `PACKAGE_USAGE_STATS` |
| **Profiles** | Create, edit, and switch saved configurations from Quick Settings or the Profiles screen | — |

### Home Screen Widgets

Switchly includes **6 home screen widgets** ready to drop onto your launcher:

- **Nepali Date** & **Nepali Date Compact**
- **Payment QR**
- **Quick Actions**
- **Volume** & **Volume Compact**

### Appearance, Backups & Updates

- **Look**: Keys that press in, lamps that light up, and rocker switches on paper, set in the bundled `Chango`, `B612 Mono`, and `VT323` typefaces.
- **Themes**: **Light** (default), **Dark**, and **System**.
- **Sound Effects**: Key clicks, switches, and slider notches. Quiet while the phone is on silent or vibrate, and you can turn them off in Settings.
- **Local Backup & Restore**: Export and import `.switchly` configuration snapshots locally (`notification_vault.db` is never included in exported backups).
- **Update Flavors**: Built with separate `play` (Google Play In-App Updates) and `github` (GitHub Releases update check) product flavors.

---

## Installation

> **Requirement:** Android 10 (API 29) or higher.

1. Download the appropriate APK for your device from [**Releases**](https://github.com/4bhisheksharma/switchly/releases/latest):
   - `app-arm64-v8a-release.apk` — Modern 64-bit ARM phones (most devices)
   - `app-armeabi-v7a-release.apk` — Older 32-bit ARM devices
   - `app-x86_64-release.apk` — 64-bit x86 emulators/devices
2. Install the APK on your Android device.
3. Pull down your Quick Settings shade twice, tap the **Edit** (pencil) button, and drag Switchly's tiles into your active panel.

### Optional: Grant `WRITE_SECURE_SETTINGS`

Tiles that toggle protected Android settings (**Private DNS**, **Wireless Debugging**, **Grayscale**, and **Animation Speed**) require `WRITE_SECURE_SETTINGS`. All other tiles work without it.

Grant via **ADB**:

```bash
adb shell pm grant app.utils.switchly android.permission.WRITE_SECURE_SETTINGS
```

You can also follow the in-app setup banner to grant access using **ADB** or **Shizuku** (no root required; persists across app updates and device reboots until uninstalled).

---

## Permissions & Privacy

Switchly requests sensitive permissions **only when you enable the specific tool that needs them**, and processes data strictly on-device.

| Permission / Service | Used By | Scope |
| :--- | :--- | :--- |
| `WRITE_SECURE_SETTINGS` | Private DNS, Wireless Debugging, Grayscale, Animation Speed | Modify the system setting you toggle |
| Accessibility Service (`SwitchlyAccessibilityService`) | Take Screenshot | Executes `GLOBAL_ACTION_TAKE_SCREENSHOT` and dismisses shade; reads zero screen content |
| Notification Listener (`BIND_NOTIFICATION_LISTENER_SERVICE`) | Notification Vault | Saves notifications offline in `notification_vault.db`; excluded from `.switchly` backups |
| Usage Access (`PACKAGE_USAGE_STATS`) | App Screen Time (Tiles 1–4), Public Mode, Data Pack | Reads local app usage and mobile data stats |
| Display Over Other Apps & DND (`SYSTEM_ALERT_WINDOW`, `ACCESS_NOTIFICATION_POLICY`) | Public Mode | Shows lock overlay and toggles Do Not Disturb during Public Mode |
| `CAMERA` | Scan QR | Scans QR codes locally on-device |
| `CALL_PHONE` | Balance | Dials user-triggered USSD balance codes |
| `SCHEDULE_EXACT_ALARM` | Reminders | Fires local reminders at exact times and reschedules after reboot |
| `MODIFY_AUDIO_SETTINGS` | Volume Control | Reads and updates audio stream levels |
| `FOREGROUND_SERVICE` / `_SPECIAL_USE` | Caffeine, Public Mode | Keeps screen-awake and lockdown timers active |

Read the full [Privacy Policy](PRIVACY_POLICY.md) for complete details.

---

## Building from Source

Switchly is built with **Flutter** and **Kotlin**.

```bash
git clone https://github.com/4bhisheksharma/switchly.git
cd switchly
flutter pub get

# Build GitHub release split APKs
flutter build apk --release --flavor github --split-per-abi
```

The default `play` flavor is also configured in [`android/app/build.gradle.kts`](android/app/build.gradle.kts) (`Java 17`, `minSdk 29`).

---

## License

This project is licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](LICENSE) for details.

```text
Copyright (C) 2026 Abhishek Sharma
```
