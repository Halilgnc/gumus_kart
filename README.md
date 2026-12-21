<p align="center">
  <img src="assets/images/gumus_kart_logo.png" alt="Gümüş Kart Logo" width="110" />
</p>

<h1 align="center">Gümüş Kart — Smart Urban &amp; Regional Transit App</h1>

<p align="center">
  A comprehensive Flutter mobility application uniting Gümüşhane city transit, real-time map tracking, digital wallet payments, dynamic QR boarding, intercity minibus ticketing (Trabzon &amp; Bayburt), and an accessible 65+ Senior Mode.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.5+-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Version-2.0.0-E06820" alt="Version" />
  <img src="https://img.shields.io/badge/Tests-44%20Passing-16A34A" alt="Tests" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-333333" alt="Platform" />
  <img src="https://img.shields.io/badge/Theme-Light%20%26%20Dark%20Mode-1B1B1E" alt="Theme" />
</p>

---

## Overview

**Gümüş Kart** is designed as a realistic end-to-end public transportation super-app tailored to Gümüşhane's mountainous valley geography, university commuter needs, and winter driving conditions. It covers **18 screens**, **6 modular `UlasimProvider` part extensions**, **7 core services**, and **4 reusable map/boarding components**, verified by **44 automated unit & widget tests**.

## System Flowchart

The complete end-to-end system flow — from launch and role-based onboarding through all 7 feature modules, state management, local storage, and external APIs:

<p align="center">
  <img src="docs/system_flowchart.png" alt="Gümüş Kart Complete System Flowchart" width="100%" />
</p>

- Vector version: [docs/system_flowchart.svg](docs/system_flowchart.svg)

---

## Key Features

### Transit & Navigation
- **Routes & Timetables (`hatlar_ekrani.dart`, `duraklar_ekrani.dart`):** 6 active city lines and 18 stops with outbound/return direction toggle, Weekday / Saturday / Sunday schedules, and favorite route pinning.
- **4-Layer Live Vehicle Tracking (`canli_takip_ekrani.dart`):** Interactive map with **Street HD**, **Hybrid Satellite**, **3D Terrain**, and **Night Driving** layers, animated vehicles along valley road geometry, and live ETA/load telemetry.
- **Passenger-Focused Vehicle Detail Sheet (`arac_detay_sheet.dart`):** Next stop, ETA, occupancy badge, one-tap stop alarm setup, walking directions to the nearest stop in Google/Apple Maps, and native trip sharing (`url_launcher`, `share_plus`).
- **Directions & Live Weather (`yol_tarifi_ekrani.dart`, `hava_servisi.dart`):** A → B route planning, GPS nearest-stop detection, and real-time Open-Meteo weather with winter ice warnings.

### Digital Wallet, Payments & QR Boarding
- **Multi-Card Wallet (`cuzdan_ekrani.dart`):** Manual physical 29 Gümüş Kart linking (with kiosk map shortcut), card renaming, tariff switching, balance-transfer deletion, P2P balance transfers, monthly summary, and customizable auto top-up rules.
- **Card Payment & 3D Secure Flow (`odeme_ekrani.dart`):** Formatted card input with TROY / VISA / Mastercard detection, saved cards, simulated 6-digit 3D Secure SMS verification, and digital receipt.
- **60-Second Dynamic QR Boarding & 60-Min Transfers (`qr_binis_sheet.dart`):** Countdown-protected QR pass with dynamic fares (Full `₺30`, Student `₺25`, Short Distance `₺20`), automatic **50% 60-minute transfer discount** (`₺15` Full / `₺12.50` Student on a different line) with live home-screen countdown, and low-balance local notifications (`bildirim_servisi.dart`).
- **Offline Mode & Sync Queue (`baglanti_servisi.dart`, `cevrimdisi_yonetimi.dart`):** Live offline banner, cached Open-Meteo weather timestamps, up to 3 queued offline QR rides & feedback reports, card-checkout offline guard, and a Profile test toggle.
- **Municipal Admin Panel (`yonetici_ekrani.dart`, `yonetici_yonetimi.dart`):** 4-tab admin dashboard (`admin@gumushane.bel.tr` / `admin29`) with KPI summary, Student/65+ visa approvals, instant announcement & ice-warning broadcasting, and live city-wide fare updates.

### Regional Intercity Ticketing
- **Gümüşhane ↔ Trabzon & Bayburt (`sehirler_arasi_ekrani.dart`, `bilet_al_ekrani.dart`):** Bidirectional minibus schedules via Yeni Zigana Tunnel and Vauk Pass, 7-day date picker, 16-seat **2+1** interactive seat map, direct card or wallet checkout, PNR/QR tickets, and refundable cancellation.

### Accounts, Security & Accessibility
- **Multi-Account Local Auth & Guest Mode (`giris_ekrani.dart`, `hesap_servisi.dart`):** Sign In, Sign Up (Student / Full / 65+ Senior), KVKK consent, salted password hashing, 4-digit transfer PIN, student visa renewal, and restricted guest browsing.
- **65+ Accessible Senior Dashboard (`sade_ana_ekrani.dart`):** High-contrast, large-text 3-tab interface centered on bus times and free `₺0.00` QR boarding.
- **Light & Warm Obsidian Dark Theme (`gumus_tema.dart`):** Consistent dark/light support across all screens, maps, and sheets.

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point, Provider & theme setup
├── data/
│   └── ornek_veri.dart           # Seed transit lines, stops, kiosks & regional schedules
├── models/
│   └── models.dart               # Immutable domain models (Card, Line, Stop, Ticket, Account)
├── theme/
│   └── gumus_tema.dart           # Light & warm obsidian dark design system
├── services/
│   ├── ulasim_provider.dart      # Central ChangeNotifier state hub (modular parts)
│   ├── provider/
│   │   ├── hesap_yonetimi.dart       # Auth, guest mode, 4-digit PIN & 65+ mode
│   │   ├── cuzdan_yonetimi.dart      # Multi-card wallet, top-up, transfers & QR
│   │   ├── sefer_rota_yonetimi.dart  # Schedules, routing, alarms & live trips
│   │   ├── sehirler_arasi_yonetimi.dart # Trabzon & Bayburt ticketing & refunds
│   │   ├── cevrimdisi_yonetimi.dart  # Offline state & pending sync queue
│   │   └── yonetici_yonetimi.dart    # Admin panel: news, tariffs & visa review
│   ├── baglanti_servisi.dart     # Lightweight connectivity check helper
│   ├── hesap_servisi.dart        # Local multi-account auth, salted hashing & PIN
│   ├── harita_rota_servisi.dart  # Realistic route geometry & vehicle motion math
│   ├── hava_servisi.dart         # Open-Meteo live weather & ice alert service
│   ├── konum_servisi.dart        # Geolocator permissions & GPS helper
│   └── bildirim_servisi.dart     # Local notification bridge (low balance alerts)
├── screens/                      # 18 feature screens (Auth, Home, Senior Mode, Admin, Map, Wallet, Tickets...)
└── widgets/                      # Reusable UI, map layers, QR pass & vehicle detail sheet
docs/
├── system_flowchart.png          # High-resolution system architecture flowchart
└── system_flowchart.svg          # Editable vector source
```

---

## Tech Stack

| Category | Packages / APIs |
| :--- | :--- |
| Framework | Flutter (`^3.5.0`), Dart |
| State Management | `provider` |
| Maps & Geolocation | `flutter_map`, `latlong2`, `geolocator` |
| Local Persistence | `shared_preferences` |
| Networking & Weather | `http`, Open-Meteo API |
| Native Integrations | `url_launcher`, `share_plus`, Android Notification Channel |
| Preview & Tooling | `device_preview`, `flutter_lints` |

---

## Getting Started

### Prerequisites
- Flutter SDK (`^3.5.0`)
- Android Emulator, physical Android device, or Google Chrome

### Installation

```bash
git clone https://github.com/Halilgnc/gumus_kart.git
cd gumus_kart
flutter pub get
flutter run
```

To preview in Chrome (Web):

```bash
flutter run -d chrome
```

*(On Windows, you can also launch `iphone_onizleme.bat` for a framed mobile preview.)*

### Demo Accounts
- **Passenger Demo:** Tap **Demo Hesapla Hızlı Gir** (`elif@gumushane.edu.tr`), continue as a **Guest**, or register a new **Student / Full / 65+ Senior** account locally.
- **Municipal Admin Demo:** Tap **Belediye Yönetici Girişi (Demo)** (`admin@gumushane.bel.tr` / `admin29`) to access KPI summaries, Student/65+ visa approvals, instant announcement/ice-warning broadcasting, and live tariff editing.
- **Offline Test Mode:** Enable **"Çevrimdışı Modu Test Et"** inside the **Profile** screen to test the offline banner, cached weather timestamp, 3-ride QR queue limit, and automatic sync on reconnect.

---

## Testing

The project includes **44 automated unit & widget tests** covering routing, dark mode, profile/visa renewal, road geometry, timetables, multi-card wallet, auto top-up, intercity ticketing, multi-account isolation, real-clock live tracking, 60-min transfer discounts, offline sync queueing, and municipal admin operations:

```bash
flutter test
```

Latest status: **`44/44 passing`** and `flutter analyze` reports **`No issues found!`**.

---

## Roadmap

- [x] **Offline Mode:** Connectivity banner, cached Open-Meteo weather timestamps, offline PNR tickets, and queued 3-ride QR boarding & feedback sync.
- [x] **Municipal Admin Panel & 60-Min Transfers:** Role-based admin dashboard for visas, news/ice alerts, live fares, and automatic 50% transfer discounts.
- [x] **Automated Test Suite:** 44 passing unit & widget tests across core user and admin flows.
- [ ] **NFC Card Reading:** Tap physical 29 Gümüş Kart to inspect balance and write pending online top-ups.
- [ ] **Cloud Backend:** Connect `YerelHesapServisi` and `UlasimProvider` to Firebase Auth & Cloud Firestore (live shared intercity seat inventory and cloud announcements).
- [ ] **Production Release:** Signed Android `.apk` build for direct device installation.

---

## Disclaimer

This repository is a **portfolio & academic prototype**. Payment card entry, 3D Secure verification, vehicle telemetry simulation, and account storage operate locally on-device for demonstration purposes and do not process real financial transactions. Map tiles are provided by OpenStreetMap and Esri with attribution.
