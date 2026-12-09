<p align="center">
  <img src="assets/icons/app_logo.png" alt="Proximity Alarm Logo" width="120" height="120" />
</p>

# 🚨 Proximity Alarm — Location-Aware Transit & Arrival Alarm

> **Select your destination and set an alert boundary for your trip.**

<p align="center">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.47.4-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.13.3-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" /></a>
  <a href="https://developer.android.com"><img src="https://img.shields.io/badge/Android-API%2024%2B%20(7.0%20--%2015)-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" /></a>
  <a href="https://github.com/ysathyasai/proximity-alarm/actions/workflows/flutter-tests.yml"><img src="https://github.com/ysathyasai/proximity-alarm/actions/workflows/flutter-tests.yml/badge.svg?branch=main" alt="Flutter checks" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge" alt="License" /></a>
</p>

### 💡 Where It Is Used — The Commuter Journey Flow

```text
┌─────────────────┐      ┌──────────────────────┐      ┌───────────────────────────┐      ┌─────────────────────────┐
│ 1. SET LOCATION │ ──►  │ 2. SLEEP (OPTIONAL)  │ ──►  │ 3. RUNS EFFICIENTLY IN BG │ ──►  │ 4. RINGS WHEN NEARBY    │
│ Search stop/pin │      │ Rest or read freely  │      │ Low-power adaptive GPS    │      │ Alert radius or ETA hit │
└─────────────────┘      └──────────────────────┘      └───────────────────────────┘      └─────────────────────────┘
```

> **"You set the location ➔ You sleep (Optional) ➔ It will run efficiently in the bg, according to the location set ➔ It will ring when you're nearby accordingly to the set location and parameters such as time and the location distance."**

#### 🚌 Common Everyday Transit Scenarios:
- **Daily Bus & Metro Commutes:** Avoid overshooting crowded transfer stations or depot stops on daily work and university commutes.
- **Overnight Sleeper Trains:** Nap peacefully on overnight berths without setting flawed fixed-time alarms that ring miles early during track delays or fail if the train runs early.
- **Late-Night Rideshares & Shuttles:** Rest your eyes after long flights or late-night shifts; your phone wakes you safely before arriving home.

---

## 📋 Table of Contents

- [1. Problem Statement & The Transit Dilemma](#1-problem-statement--the-transit-dilemma)
- [2. Core Value Proposition & Objectives](#2-core-value-proposition--objectives)
- [3. Key Features](#3-key-features)
- [4. Samsung One UI Clock Experience](#4-samsung-one-ui-clock-experience)
- [5. True Pitch Black AMOLED Mode](#5-true-pitch-black-amoled-mode)
- [6. Technology Stack & Dependencies](#6-technology-stack--dependencies)
- [7. High-Level System Architecture](#7-high-level-system-architecture)
- [8. Transit State Machine & Alarm Lifecycle](#8-transit-state-machine--alarm-lifecycle)
- [9. Hardware & Operating System Integrations](#9-hardware--operating-system-integrations)
- [10. Project Directory & File Structure](#10-project-directory--file-structure)
- [11. User Customization & Configuration Matrix](#11-user-customization--configuration-matrix)
- [12. Production Release Builds & Size Optimization](#12-production-release-builds--size-optimization)
- [13. Battery Optimization & OEM Killer Whitelist](#13-battery-optimization--oem-killer-whitelist)
- [14. Installation & Developer Quick Start](#14-installation--developer-quick-start)
- [15. Automated Testing & Verification Suite](#15-automated-testing--verification-suite)
- [16. Privacy & Permissions Governance](#16-privacy--permissions-governance)
- [17. Frequently Asked Questions (FAQ)](#17-frequently-asked-questions-faq)
- [18. Contributing Guidelines](#18-contributing-guidelines)
- [19. License & Acknowledgments](#19-license--acknowledgments)

---

## 1. Problem Statement & The Transit Dilemma

Every day, millions of commuters fall asleep on buses, commuter rail, subways, and long-distance trains. Traditional clock alarms or countdown timers are fundamentally flawed for physical transit:

1. **Traffic & Unpredictable Speed:** A fixed clock alarm set for 7:30 AM cannot know if your bus is held up by a highway bottleneck or running ahead of schedule on open expressway stretches. If traffic slows, your timer rings 15 kilometers early, breaking your sleep prematurely; if traffic speeds up, you blow straight past your station while fast asleep.
2. **Transit Anxiety & Sleep Deprivation:** Commuters are forced into a state of "vigilant hyper-awareness" — constantly jolting awake every few minutes, checking phone screens, and opening navigation apps, leading to fatigue and battery exhaustion.
3. **Audio Blockades:** Standard notifications are often silenced by system Do Not Disturb (DND) modes or muffled by media playback (Spotify, podcasts, YouTube Music).

**Proximity Alarm solves this by tethering the wake-up trigger directly to real-world geospatial coordinates and velocity-aware arrival physics.**

---

## 2. Core Value Proposition & Objectives

- **Dual-Condition Arrival Detection:** With a usable location fix, checks the selected radius or, when enabled, the ETA preparation window.
- **Android Alarm Audio:** Requests alarm audio usage and audio focus. Audible alerts depend on Android settings and alarm volume.
- **Adaptive Location Updates:** Adjusts location update settings by distance and monitoring profile. Battery savings have not been benchmarked here.
- **Native System Clock Aesthetic:** Designed following the **Samsung One UI Clock** visual ergonomics — featuring smooth volume escalation, sound previews, tactile haptics, snooze presets, and an OLED Pitch Black theme.
- **Offline Proximity Checks:** Direct-distance calculations can work without internet once a destination is saved. Monitoring still needs usable location fixes, which may be unavailable underground or in tunnels.

---

## 3. Key Features

### 📍 Intelligent Geofencing & ETA Engine
- **Dual Trigger Matrix:** Combines physical radial boundary checking with speed-weighted estimated time of arrival (ETA) calculation.
- **GPS Glitch Rejection:** Automatically filters out GPS fixes with horizontal accuracy errors exceeding 65 meters.
- **Teleportation Rejection:** Discards sudden GPS jumps exceeding 250 km/h (70 m/s), preventing cell tower handoff anomalies from prematurely triggering alarms.
- **Stationary Fallback Logic:** Automatically defaults to physical radius triggers when the vehicle is stationary at signals or depot stops.

### 🎵 Custom Audio & Synthesized Alarm Tones
- **Device Storage Audio Picker:** Select your personal music, ringtones, or alarm tracks (`.mp3`, `.wav`, `.m4a`, `.ogg`, `.flac`) directly from phone storage via native file picker.
- **Synthesized Radar & Chime Presets:** Includes 4 custom synthesized audio assets (`radar.wav`, `transit_chime.wav`, `siren.wav`, `bell.wav`) generated with pure sine mathematics.
- **Graceful Audio Fallback:** If an external audio file is moved, renamed, or deleted from phone storage, the alarm engine seamlessly defaults to the built-in radar tone with zero crash risk.

### ⏰ Samsung One UI Clock Ergonomics
- **Ambient Ringtone Cards:** Clean grouped cards with live playback preview toggles.
- **Gradual Volume Escalation:** Starts gently at 20% volume and smoothly ramps to 100% over 5s, 10s, 15s, or 20s.
- **Tactile Haptic Rhythms:** Hardware vibration patterns including Continuous Pulse, Standard Pulses, Heartbeat Rhythm, and Urgent SOS.
- **Customizable Snooze Presets:** 2, 3, 5, 10, or 15-minute snooze durations.
- **Auto-Snooze Ringing Timeout:** 1, 2, 3, 5, 10 minutes or continuous ringing to avoid draining battery if unattended.

### 🖤 Pitch Black AMOLED (`#000000`) Mode
- **Zero OLED Pixel Emission:** True `#000000` pitch black background, `#0C0C0C` card surfaces, and `#1E1E1E` subtle dividers.
- **Night Nap Mode:** Ultra-dim minimalist dashboard showing only vital transit telemetry (distance, ETA, velocity, and live clock), completely eliminating cabin glare.
- **Dark display:** Pure black can reduce the power used by black pixels on OLED screens. Actual display power depends on the device, brightness, and screen content.

### 🔄 Resilience & Transit Recovery
- **Restore on reopen:** The app can restore a saved active journey started less than 12 hours ago when you reopen it. It does not automatically start monitoring at boot. Reopen the app and confirm the journey is active after a restart.
- **Android Foreground Service:** An ongoing notification shows when the location service is active.
- **Offline OpenStreetMap Integration:** 10-query LRU address search cache and geodesic routing fallback.
- **External Map Launcher:** One-tap action button opens the target coordinates in pre-downloaded offline Google Maps or device navigation.
- **Interactive Transit Simulator:** Built-in "Simulate Approach" tool allows testing alarm triggers, vibration patterns, and audio escalation in seconds without boarding a bus.

---

## 4. Samsung One UI Clock Experience

Proximity Alarm adopts the clean, accessible, and tactile visual language of **Samsung One UI Clock**:

```
┌────────────────────────────────────────────────────────┐
│                   ALARM SOUND & VOLUME                 │
├────────────────────────────────────────────────────────┤
│  🎵 Radar Pulse                           (●) Selected │
│  🎵 Transit Chime                         ( )          │
│  🎵 Siren Alert                           ( )          │
│  🎵 Classical Bell                        ( )          │
│  📁 Custom Audio: "Morning_Transit.mp3"   ( )          │
│                                                        │
│  [ ▶ Preview Sound ]   [ 📁 Choose Audio File... ]     │
├────────────────────────────────────────────────────────┤
│  Alarm Volume                                     100% │
│  🔈 ━━━━━━━●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ 🔊    │
│                                                        │
│  Gradual Volume Escalation                             │
│  [ Off ]   [ 5s ]   [ 10s (Recommended) ]   [ 20s ]    │
├────────────────────────────────────────────────────────┤
│  Vibration Pattern                                     │
│  [ Continuous Pulse ]  [ Test Vibration ]              │
├────────────────────────────────────────────────────────┤
│  Snooze Duration                                       │
│  [ 2 min ]   [ 3 min ]   [ 5 min (Default) ]  [ 10 min]│
└────────────────────────────────────────────────────────┘
```

When the alarm fires, the **Alarm Ringing Screen** presents:
- **Large Digital Tabular Clock:** Real-time clock in `hh:mm:ss a` format.
- **Animated Concentric Sonar Ripples:** Pulsing visual rings indicating active arrival radius detection.
- **High-Contrast Arrival Badge:** Clear destination title, final distance, and arrival timestamp.
- **Large Tactile Buttons:** Oversized Dismiss (Primary Red) and Snooze (Outlined Amber) touch targets for groggy commuters waking up from deep sleep.

---

## 5. True Pitch Black AMOLED Mode

Unlike standard dark modes that use dark grey (`#121212`) or slate (`#1E1E2E`), Proximity Alarm features an authentic **Pitch Black AMOLED** theme:

| Property | Standard Dark Theme | Pitch Black AMOLED Theme |
| :--- | :--- | :--- |
| **Scaffold / Background** | `#0D1117` (Deep Slate) | **`#000000` (Pure Black — Pixels OFF)** |
| **Card Surface** | `#161B22` (Dark Charcoal) | **`#0C0C0C` (Subtle OLED Surface)** |
| **Card Borders** | `#30363D` (Slate Grey) | **`#1E1E1E` (Low-Contrast Boundary)** |
| **Text Primary** | `#FFFFFF` | **`#FFFFFF`** |
| **Night Glare** | Dark gray background | **Black background; bright text and icons remain visible** |

---

## 6. Technology Stack & Dependencies

| Layer | Component | Version | Purpose & Technical Justification |
| :--- | :--- | :--- | :--- |
| **Framework** | **Flutter** | `3.47.4` | Modern declarative reactive UI framework targeting native Android AOT. |
| **Language** | **Dart** | `3.13.3` | Type-safe, null-safe compiled client language with sound type analysis. |
| **Architecture** | **Provider** | `6.1.5` | Clean reactive state management isolating UI from background services. |
| **Location** | **Geolocator** | `14.1.2` | High-accuracy GPS position stream, distance calculations, and hardware listeners. |
| **Background** | **Flutter Foreground Task** | `11.0.3` | Native Android foreground service lifecycle management with persistent notifications. |
| **Audio** | **AudioPlayers** | `6.8.1` | Native Android `STREAM_ALARM` audio playback with exclusive audio focus request. |
| **Storage Picker** | **File Picker** | `13.4.0` | Secure OS-level document picker for custom user audio files (`.mp3`, `.wav`, `.m4a`). |
| **Mapping** | **Flutter Map + LatLong2** | `8.3.2` | Fast vector/raster tile rendering with custom geofence overlays and route polylines. |
| **Geocoding** | **OSM Nominatim API** | REST | Public place search and reverse geocoding. See [network and release limits](#16-privacy--permissions-governance). |
| **Routing** | **OSRM Demo API** | REST | Road-following route geometry with Haversine geodesic fallback for offline journeys. |
| **Notifications** | **Flutter Local Notifications**| `22.3.3` | Heads-up alerts and Android full-screen intent lock-screen alarm triggers. |
| **Haptics** | **Vibration** | `3.2.1` | Native hardware vibration patterns (SOS, heartbeat, continuous pulse). |
| **Persistence** | **SharedPreferences** | `2.5.6` | High-speed local key-value JSON storage for preferences, history, and recovery. |
| **Icons & Font** | **Cupertino Icons** | `1.0.8` | Tree-shaken icon font with 99.2% dead code stripping. |

---

## 7. High-Level System Architecture

The following diagram illustrates the unidirectional data flow and hardware integration:

```
┌────────────────────────────────────────────────────────────────────────┐
│                        HARDWARE / SENSOR LAYER                         │
│  [ GPS / GNSS Hardware ]     [ Accelerometer ]     [ Phone Storage ]   │
└───────────────────┬──────────────────────────────────────────┬─────────┘
                    │ Raw GPS Stream                           │ Audio Files
                    ▼                                          ▼
┌──────────────────────────────────────────────┐   ┌─────────────────────┐
│             LOCATION ENGINE                  │   │   FILE PICKER API   │
│  - Accuracy Filter (< 65m)                   │   │   (.mp3, .wav, etc) │
│  - Teleportation Rejector (< 250 km/h)       │   └──────────┬──────────┘
│  - Adaptive Throttle (15m - 250m)            │              │
└───────────────────┬──────────────────────────┘              │
                    │ Filtered Lat/Lng                        │
                    ▼                                         ▼
┌────────────────────────────────────────────────────────────────────────┐
│                      BACKGROUND SERVICE & STATE                        │
│  - Foreground Service (Notification Keep-Alive)                        │
│  - JourneyProvider (State Machine & Telemetry Tracking)                │
│  - GeoUtils (Haversine Distance & Moving Velocity ETA)                 │
│  - Saved trip state (restore when the app is reopened)                 │
└───────────────────┬────────────────────────────────────────────────────┘
                    │ Geofence Hit OR ETA <= Buffer
                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                          ALARM ENGINE LAYER                            │
│  - Android alarm audio (subject to system policy)                     │
│  - Transient exclusive audio focus request                            │
│  - Smooth Escalation Ramp (20% -> 100% Volume over 10s)                │
│  - Hardware Vibration Loops (Pulse / Heartbeat / SOS)                  │
│  - Lock-Screen Full-Screen Intent Notification                         │
└───────────────────┬────────────────────────────────────────────────────┘
                    │
                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                       PRESENTATION & UI LAYER                          │
│  - Samsung One UI Clock Settings & Ambient Sound Cards                 │
│  - Animated Concentric Sonar Waves & Real-Time Tabular Clock           │
│  - OLED Pitch Black Night Nap Dashboard (#000000)                      │
│  - Interactive Transit Simulator & Emergency Map Launcher              │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 8. Transit State Machine & Alarm Lifecycle

```
  ┌──────────────┐
  │     IDLE     │ ◄───────────────────────────────┐
  └──────┬───────┘                                 │
         │ Start Journey                           │
         ▼                                         │
  ┌──────────────┐                                 │
  │ INITIALIZING │ (Load destination, GPS Lock)    │
  └──────┬───────┘                                 │
         │ GPS Locked & Route Computed             │
         ▼                                         │
  ┌──────────────┐                                 │
  │ACTIVE TRANSIT│ (Adaptive GPS Polling: 250m/100m│
  └──────┬───────┘                                 │
         │ Distance < 3km OR ETA <= Prep Window    │
         ▼                                         │
  ┌──────────────┐                                 │
  │ APPROACHING  │ (Precision Polling: 50m / 15m)  │
  └──────┬───────┘                                 │
         │ Inside Radius OR ETA <= 0               │
         ▼                                         │
  ┌──────────────┐                                 │
  │    ALARM     ├────────────┐                    │
  │   RINGING    │            │ Snooze Pressed     │
  └──────┬───────┘            ▼                    │
         │             ┌──────────────┐            │
         │ Dismiss     │   SNOOZED    │            │
         │             └──────┬───────┘            │
         │                    │ Snooze Expired     │
         │                    └──────►─────────────┘
         ▼
  ┌──────────────┐
  │  COMPLETED   │ ────────────────────────────────┘
  └──────────────┘ (Save to History, Reset Hardware)
```

---

## 9. Hardware & Operating System Integrations

### 1. Android foreground monitoring

The Android location foreground service uses an ongoing notification and can hold a wake lock during monitoring. That is not an exemption from device restrictions or a guarantee of location updates. The service does not start automatically at boot, and its manifest config stops it when its task is removed.

### 2. Alarm volume and Do Not Disturb

The player requests Android alarm audio usage and transient audio focus. Media can pause if Android grants focus and the other app responds to it. The app does not override Do Not Disturb. Check alarm volume and which sounds are allowed in [Android's interruption settings](https://support.google.com/android/answer/9069335), then test alerts with your usual settings before relying on them.

### 3. Adaptive location updates

Each profile uses a movement threshold to request updates. These values describe configuration, not guaranteed delivery intervals or measured power use.

| Distance remaining | Responsive | Balanced | Battery Saver |
| :--- | ---: | ---: | ---: |
| Over 10 km | 50 m | 100 m | 250 m |
| Over 3 km, up to 10 km | 25 m | 50 m | 100 m |
| Over 1 km, up to 3 km | 10 m | 15 m | 35 m |
| Up to 1 km | 3 m | 5 m | 10 m |

On Android, the requested update interval is 15 seconds for a filter of at least 100 m, 8 seconds for at least 35 m, and 3 seconds for smaller filters. Actual delivery depends on Android and available location fixes.

---

## 10. Project Directory & File Structure

```text
proximity-alarm/
├── android/                             # Native Android Gradle configuration (Gradle 9.3)
│   └── app/src/main/
│       ├── AndroidManifest.xml          # Location services, wake lock & intent filters
│       └── res/mipmap-*/ic_launcher.png # High-res generated launcher icons across all DPIs
├── assets/
│   ├── icons/
│   │   └── app_logo.png                 # High-resolution 512x512 official app brand logo
│   └── sounds/                          # Synthesized pure PCM wav alarm tones
│       ├── radar.wav                    # Default pulsing radar tone (880 Hz / 1760 Hz)
│       ├── transit_chime.wav            # Melodic 4-note major transit chime
│       ├── siren.wav                    # Modulated emergency alert sweep
│       └── bell.wav                     # Harmonically rich acoustic bell strike
├── lib/
│   ├── core/
│   │   ├── constants/
│   │   │   └── app_constants.dart       # Default boundaries, timeouts, vibration keys, and colors
│   │   ├── theme/
│   │   │   └── app_theme.dart           # Light, Dark, and Pitch Black AMOLED (#000000) themes
│   │   └── utils/
│   │       ├── formatters.dart          # Localized distance (km/mi), duration, and time formatters
│   │       ├── geo_utils.dart           # Haversine distance, bearings, GPS filters, and velocity ETA
│   │       └── permission_utils.dart    # Android location, notification, and battery checks
│   ├── data/
│   │   ├── models/
│   │   │   ├── app_settings.dart        # User preferences (Theme, Ringtone, Timing, Escalation)
│   │   │   ├── destination.dart         # Saved transit stops with coordinates and category tags
│   │   │   └── journey.dart             # Active transit session, GPS history, and journey outcomes
│   │   └── repositories/
│   │       └── local_storage_repository.dart # SharedPreferences JSON persistence layer
│   ├── presentation/
│   │   ├── screens/
│   │   │   ├── active_journey_screen.dart    # Live tracking telemetry & OLED Night Nap display
│   │   │   ├── alarm_screen.dart             # Samsung Clock style alarm ringing interface
│   │   │   ├── destination_picker_screen.dart# Interactive OSM map pin drop & address search
│   │   │   ├── home_screen.dart              # Main monitor dashboard with active journey banner
│   │   │   ├── journey_history_screen.dart   # Trip timeline, statistics & breakdown sheet
│   │   │   ├── saved_destinations_screen.dart# Categorized bookmarks with live proximity
│   │   │   └── settings_screen.dart          # Samsung One UI Clock preferences & custom audio
│   │   └── widgets/
│   │       ├── app_logo.dart                 # Dynamic brand logo widget with glow support
│   │       ├── battery_guidance_sheet.dart   # OEM battery killer prevention guidance modal
│   │       ├── destination_search_bar.dart   # Nominatim search with LRU offline cache
│   │       ├── metric_badge.dart             # Distance, ETA, speed, and geofence cards
│   │       ├── proximity_map.dart            # FlutterMap with auto-follow camera & route polyline
│   │       └── radius_selector.dart          # Interactive alert radius chips and slider
│   ├── providers/
│   │   ├── journey_history_provider.dart     # History state & trip statistics calculation
│   │   ├── journey_provider.dart             # Core transit state machine & GPS manager
│   │   ├── saved_destinations_provider.dart  # Bookmarks state with category filtering
│   │   └── settings_provider.dart            # Reactive preferences state
│   ├── services/
│   │   ├── alarm_service.dart                # STREAM_ALARM audio player & custom file playback
│   │   ├── background_monitoring_service.dart# Android Foreground Service lifecycle
│   │   ├── geocoding_service.dart            # Throttled Nominatim address lookup
│   │   ├── location_service.dart             # Adaptive GPS position stream & watchdog
│   │   ├── map_launcher_service.dart         # Offline Google Maps geo-intent launcher
│   │   ├── notification_service.dart         # Ongoing notification & full-screen alarm
│   │   └── routing_service.dart              # OSRM road route geometry & geodesic fallback
│   └── main.dart                             # MultiProvider app entrypoint
├── test/
│   ├── unit/
│   │   ├── geo_utils_test.dart               # Distance, bearing, speed, and ETA unit tests
│   │   ├── models_and_storage_test.dart      # JSON serialization, deduplication, and persistence tests
│   │   └── routing_and_arrival_test.dart     # Geofence triggers, single-trigger invariant tests
│   └── widget_test.dart                      # Home, Settings, Active Journey, and Alarm widget tests
└── tool/
    ├── generate_icons.py                     # Mathematical SDF generator for launcher icons
    └── generate_sounds.dart                  # High-fidelity PCM wav sound synthesizer
```

---

## 11. User Customization & Configuration Matrix

Every aspect of Proximity Alarm is fully customizable by the user:

| Preference | Available Options | Default | Description |
| :--- | :--- | :--- | :--- |
| **Theme Style** | System, Light, Dark, **Pitch Black** | `System` | Pitch Black turns off OLED pixels (`#000000`). |
| **Accent Theme** | Sapphire Blue, Emerald, Sunset, Violet, Crimson, Cyan | `Sapphire Blue` | Accent palette across buttons, rings, and map circles. |
| **Alert Radius** | 500m, 1 km, 2 km, 3 km, 5 km, Custom (up to 10 km) | `2000m (2 km)` | Physical boundary that fires the waking alarm. |
| **Preparation Window** | 2, 3, 5, 8, 10, 15, 20, 30 minutes | `5 minutes` | Advance waking window based on velocity ETA. |
| **Alarm Ringtone** | Radar, Transit Chime, Siren, Bell, **Custom File** | `Radar Pulse` | Custom audio from phone storage or synthesized tones. |
| **Custom Audio File** | Any valid `.mp3`, `.wav`, `.m4a`, `.ogg`, `.flac` | `None` | Path to audio file selected via system file picker. |
| **Alarm Volume** | Slider from 10% to 100% | `100%` | Android `STREAM_ALARM` hardware output level. |
| **Volume Escalation** | Off (Instant), 5s, 10s, 15s, 20s ramp-up | `10s ramp` | Smoothly ramps volume from 20% to 100%. |
| **Vibration Rhythm** | Continuous, Pulse, Heartbeat, SOS, None | `Continuous` | Hardware vibration sequencing pattern. |
| **Snooze Duration** | 2, 3, 5, 10, 15 minutes | `5 minutes` | Duration the alarm stays silent after snooze tap. |
| **Alarm Timeout** | 1, 2, 3, 5, 10 minutes, Continuous | `5 minutes` | Automatically snoozes if alarm is left unattended. |
| **Distance Units** | Metric (`km`, `m`), Imperial (`mi`, `ft`) | `Metric` | Units displayed across all HUDs and map scales. |
| **Monitoring Profile**| Balanced, High Precision, Battery Saver | `Balanced` | GPS polling interval and distance filter preset. |

---

## 12. Production Release Builds & Size Optimization

The APKs on the [v1.0.0 release](https://github.com/ysathyasai/proximity-alarm/releases/tag/v1.0.0) are historical artifacts. They do not contain later fixes on `main`. These sizes are downloads, not installed sizes.

| APK | Architecture | Download size |
| :--- | :--- | ---: |
| `app-arm64-v8a-release.apk` | ARM 64-bit | 20.7 MiB |
| `app-armeabi-v7a-release.apk` | ARM 32-bit | 18.3 MiB |
| `app-x86_64-release.apk` | x86 64-bit | 22.2 MiB |
| `app-release.apk` | Universal | 56.3 MiB |

For a local Android build, use the [developer setup](#14-installation--developer-quick-start), then run:

```bash
flutter build apk --release --split-per-abi
flutter build appbundle --release
```

Split APKs go under `build/app/outputs/flutter-apk/`. The checked-in [Gradle config](android/app/build.gradle.kts) uses debug signing for the release build type. Set up release signing separately before distributing a build. The test workflow does not build or publish packages.

---

## 13. Battery Optimization & OEM Killer Whitelist

Background restrictions vary by phone and Android version. If tracking stops with the screen locked, these settings may help. They do not guarantee alarm delivery; test an alert on your phone before a longer trip.

### 1. Samsung Devices (One UI)
1. Open **Settings → Apps → Proximity Alarm → Battery**.
2. Change the battery setting from *Optimized* to **Unrestricted**.
3. Open **Settings → Device Care → Battery → Background usage limits**.
4. Confirm Proximity Alarm is **not** present in *Sleeping apps* or *Deep sleeping apps*.

### 2. Xiaomi / Redmi / POCO Devices (MIUI & HyperOS)
1. Open **Settings → Apps → Manage Apps → Proximity Alarm**.
2. Toggle **Autostart** to **ON**.
3. Under **Battery Saver**, select **No Restrictions**.
4. Lock the app in the recent apps overview (swipe down on the card and tap the lock icon).

### 3. OnePlus / Realme / Oppo Devices (OxygenOS & ColorOS)
1. Open **Settings → Battery → Advanced / More Settings → Optimize Battery Use**.
2. Find Proximity Alarm and select **Don't Optimize**.
3. In **App Info → Battery Usage**, enable **Allow background activity** and **Allow auto-launch**.

### 4. Built-in In-App Diagnostic Tool
Tap the **Battery Shield** icon in the top app bar of Proximity Alarm at any time to open the built-in diagnostic sheet, which detects your OEM and provides a direct one-tap shortcut to your phone's system battery whitelist.

---

## 14. Installation & Developer Quick Start

Use [Flutter 3.47.4](https://docs.flutter.dev/install/archive) with its bundled Dart 3.13.3 to match the GitHub workflow. Android builds also need the [Android toolchain](https://developer.android.com/studio) and JDK 17. The app declares a minimum Android API of 24; that minimum does not mean every device at or above it has been tested.

```bash
git clone https://github.com/ysathyasai/proximity-alarm.git
cd proximity-alarm
flutter --no-version-check --version
flutter --no-version-check pub get --enforce-lockfile
flutter --no-version-check test --no-pub --reporter expanded
git diff --exit-code -- pubspec.lock
```

To try the app on an Android device or emulator after setup, connect it and run `flutter run`. [Flutter checks](.github/workflows/flutter-tests.yml) run on pull requests and pushes to `main` with read-only permissions.

---

## 15. Automated Testing & Verification Suite

The [GitHub test workflow](https://github.com/ysathyasai/proximity-alarm/actions/workflows/flutter-tests.yml) verifies the Flutter archive checksum, installs dependencies from the committed lockfile, and runs the unit and widget tests. Use the workflow run for the specific commit you are reviewing rather than treating the badge as a release certification.

| Coverage | Where to look |
| :--- | :--- |
| Location filtering, ETA, and routing retries | [Unit tests](test/unit/) |
| Alarm startup, cancellation, snooze, and saved-trip recovery | [Journey tests](test/unit/journey_startup_test.dart) and [snooze tests](test/unit/journey_snooze_test.dart) |
| Small-screen alarm controls and the Maps shortcut preference | [Widget tests](test/widget_test.dart) |

Tests use synthetic locations and mocked platform calls. A green run does not verify Android audio, vibration, lock-screen notifications, or how the app behaves under a phone's battery settings. Before relying on a build for a real trip, note the device, OS and build commit, then test while awake:

1. Start a test journey and check that the ongoing notification appears. Deny location or notification permission separately and verify that the app does not report successful monitoring when startup fails.
2. Confirm the alarm and vibration with the screen locked, using your usual volume and Do Not Disturb settings. Check that Snooze waits the selected interval and Dismiss stops the alert.
3. Turn off location during a test journey and verify the warning. Restore location and check that a usable fix updates the display. Test Wi-Fi or mobile data loss separately; losing internet is not the same as losing GPS.
4. Close and reopen the app with a recent saved journey. Confirm monitoring is active before relying on it. After a reboot, reopen the app and check again; the service does not start at boot.

---

## 16. Privacy & Permissions Governance

- **Local history and settings:** Saved destinations, journey history, and settings use on-device `SharedPreferences`.
- **Network requests:** Place search and reverse geocoding use Nominatim, road routes use OSRM, and the map requests OpenStreetMap tiles. Those services receive the queries or coordinates needed for the feature. Do not use sensitive search text in shared test evidence.
- **Known release issue:** The existing typeahead calls the public Nominatim endpoint, whose [usage policy](https://operations.osmfoundation.org/policies/nominatim/) prohibits autocomplete. Resolve this before distributing a build that uses public place search.
- **Notifications:** The urgent notification omits the stop and distance. The app asks Android to conceal sensitive notification content on secure lock screens; actual visibility depends on system settings. This does not hide the app's full-screen alarm UI.
- **Permissions Explained:**
  - `ACCESS_FINE_LOCATION`: Required to measure physical distance to your transit stop.
  - `ACCESS_BACKGROUND_LOCATION`: Requested when needed for background location access. Permission alone does not guarantee monitoring or notifications.
  - `POST_NOTIFICATIONS`: Required on Android 13+ to display the ongoing transit status notification.
  - `WAKE_LOCK`: Allows the running foreground service to request a CPU wake lock.
  - `READ_EXTERNAL_STORAGE` / `READ_MEDIA_AUDIO`: Used exclusively when you explicitly select a custom alarm tone from your phone storage.

---

## 17. Frequently Asked Questions (FAQ)

<details>
<summary><b>Does Proximity Alarm require an internet connection during the trip?</b></summary>
<p>
Direct-distance alerts can work offline once you have selected a destination and the device has a usable location fix. Place search, road routes, and map tiles can need an internet connection.
</p>
</details>

<details>
<summary><b>Will the alarm sound if my phone is on Silent or Do Not Disturb?</b></summary>
<p>
<b>It depends on your phone settings.</b> Set the alarm volume, check whether Do Not Disturb allows alarms, and test with the screen locked. Audio focus is a request, not an override of system policy.
</p>
</details>

<details>
<summary><b>What happens if my custom audio file is moved or deleted?</b></summary>
<p>
If the custom file cannot be loaded, the app attempts to use the built-in <code>radar.wav</code> tone. Alarm volume and system settings still apply.
</p>
</details>

<details>
<summary><b>How much battery does the app consume on a 2-hour trip?</b></summary>
<p>
No controlled two-hour benchmark is published here. Location availability, monitoring profile, screen use, and device power settings affect actual consumption.
</p>
</details>

---

## 18. Contributing Guidelines

Open pull requests against `main`. Describe what changed, how you reproduced the issue, and which tests you ran. Use [the locked test commands](#14-installation--developer-quick-start). For Android behavior, include the tested device, OS, relevant permissions, and whether the screen was locked. Use synthetic destinations and leave out personal addresses and coordinates.

---

## 19. License & Acknowledgments

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for complete details.

### Acknowledgments
- **[OpenStreetMap](https://www.openstreetmap.org):** Map data and Nominatim geocoding services.
- **[Project OSRM](http://project-osrm.org):** High-performance routing engines.
- **[Flutter Team](https://flutter.dev):** The cross-platform framework that makes high-performance native apps possible.

---

<p align="center">
  <b>Built with ❤️ for commuters, students, and travelers everywhere.</b><br>
  Set an alert for your destination.
</p>
