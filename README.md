<div align="center">

<img src="assets/logo/logo_white.png" alt="Switchly Logo" width="84" />

# Switchly

**Your personal Android Quick Settings toolbox — everything you need, one swipe away.**

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Android%2010%2B%20(API%2029%2B)-34D399.svg)](android/app/build.gradle.kts)
[![Release](https://img.shields.io/github/v/release/4bhisheksharma/switchly?color=7B83FF)](https://github.com/4bhisheksharma/switchly/releases/latest)

[Promo](#promo-video) · [Screenshots](#screenshots) · [Features](#features) · [Installation](#installation) · [Permissions](#permissions--privacy) · [Build](#building-from-source)

</div>

---

## Promo Video

<div align="center">

<img src="assets/promo/switchly-promo.gif" alt="Switchly promo: Nepali Patro, Payment QR, Quick Texts, Private DNS and Volume tiles in Quick Settings" width="360" />

[Download the full video with sound (25s, 11 MB MP4)](https://github.com/4bhisheksharma/switchly/raw/main/assets/promo/switchly-promo.mp4)

*See how Switchly cuts down everyday taps with Quick Settings tiles for Nepali Patro, full-screen Payment QR, Quick Texts, Private DNS, Volume controls, and more.*

</div>

---

## Screenshots

| Home | Quick Settings | Payment QR | Notification Vault |
| :---: | :---: | :---: | :---: |
| <img src="docs/play_store_assets/screenshot_1_home.png" alt="Home screen" width="200" /> | <img src="docs/play_store_assets/screenshot_2_quick_settings.png" alt="Quick Settings tiles" width="200" /> | <img src="docs/play_store_assets/screenshot_3_payment_qr.png" alt="Payment QR" width="200" /> | <img src="docs/play_store_assets/screenshot_4_notification_vault.png" alt="Notification Vault" width="200" /> |

| Nepali Calendar | Reminders | Private DNS | Everyday Tools |
| :---: | :---: | :---: | :---: |
| <img src="docs/play_store_assets/screenshot_5_nepali_calendar.png" alt="Nepali Calendar" width="200" /> | <img src="docs/play_store_assets/screenshot_6_reminders.png" alt="Reminders" width="200" /> | <img src="docs/play_store_assets/screenshot_7_private_dns.png" alt="Private DNS" width="200" /> | <img src="docs/play_store_assets/screenshot_8_everyday_tools.png" alt="Everyday Tools" width="200" /> |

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

- **Themes**: Supports **Dark**, **Light**, and **System** theme modes using the bundled `PlusJakartaSans` typeface.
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
