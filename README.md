# FocusPulse — Beat the Scroll 🎯📚

> **Mobile Application Development Competition | CITE 2026 — COMSATS University Islamabad**

**FocusPulse (Beat the Scroll)** is a full-stack mobile application built with **Flutter** and **Firebase** that helps students eliminate digital distractions through structured focus sessions, gamified rewards, anti-cheat session validation, and proximity-based discovery of nearby study-friendly spaces.

---

## 📋 Table of Contents
- [Problem Statement](#-problem-statement)
- [Core & Bonus Features](#-core--bonus-features)
- [Focus Shield (Anti-Cheat Engine)](#-focus-shield-anti-cheat-engine)
- [Architecture & Folder Structure](#-architecture--folder-structure)
- [UI/UX & HCI Design System](#-uiux--hci-design-system)
- [Tech Stack](#-tech-stack)
- [Setup & Installation](#-setup--installation)
- [Firebase Security Rules](#-firebase-security-rules)
- [Screenshots](#-screenshots)

---

## 🎯 Problem Statement
Students frequently lose valuable study hours to social media and digital distractions while struggling to find quiet, comfortable study spaces nearby. **FocusPulse** addresses both challenges by pairing an integrity-verified focus timer and reward loop with real-time GPS discovery of nearby libraries, study centres, and cafés.

---

## ✨ Core & Bonus Features

### 1. User Accounts & Cloud Persistence
- Email/Password registration, login, and logout powered by **Firebase Authentication**.
- Account-scoped storage in **Cloud Firestore** ensuring each student's study sessions, XP, streaks, daily goals, saved favourites, and submitted reviews persist across logins and devices.

### 2. Focus Timer & Daily Goal Tracking
- Preset focus durations (**25 min**, **45 min**, **60 min**) alongside customizable daily study targets.
- Complete session controls (**Start, Pause, Resume, Reset**) with live circular progress visualization.
- Real-time Home Dashboard and Progress analytics tracking **Today's Study Minutes**, **Completed Sessions**, **Daily Goal Completion (%)**, and **Current Study Streak**.

### 3. Rewards, Analytics & Live Leaderboard
- Proportional XP awarded upon verified session completion, paired with unlockable milestone badges, a rotating **Daily Challenge**, and a 7-day study bar chart.
- **Real-Time Student Leaderboard** powered by Firestore streams ranking top learners by verified XP.

### 4. Nearby Study Places & Haversine Proximity
- Requests runtime foreground location permissions (`geolocator`) to retrieve current device coordinates `(latitude, longitude)`.
- Queries an approved Places REST API with coordinates and category parameters, parsing JSON responses for **Libraries**, **Study Centres**, and **Cafés**.
- Computes exact straight-line distance from the user using the **Haversine formula**:
  $$d = 2r \arcsin\left(\sqrt{\sin^2\left(\frac{\Delta\phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta\lambda}{2}\right)}\right)$$
- Sorts all results strictly ascending by proximity (`m` / `km`) with real-time keyword search and category filter chips.

### 5. Offline Favourites, Validated Reviews & Admin Moderation
- Save and remove favourite places under `users/{uid}/favourites/{placeId}` with Firestore offline persistence enabled for offline access.
- Submit star ratings (`1–5`) and validated text reviews (`>= 5` characters) on the **Place Details** screen.
- Includes an **Admin / Review-Management** view to inspect and moderate community reviews across places.

### 6. Reliability & Graceful Error Handling
- Dedicated state views handling denied or permanently denied location permissions (with direct **Open App Settings** action), disabled GPS services, offline/no-internet states, API errors, empty search results, and invalid form inputs without crashing.

---

## 🛡️ Focus Shield (Anti-Cheat Engine)
Built to satisfy competition integrity rules against timer and XP manipulation:
- **Idempotent XP Transactions:** Each session generates a unique UUID (`sessionId`) checked inside a Firestore transaction so duplicate submissions cannot grant repeated XP.
- **Monotonic Clock Verification:** Active elapsed duration is measured using Dart's monotonic `Stopwatch` and cross-verified against `FieldValue.serverTimestamp()` on completion.
- **App-Switching Detection:** `WidgetsBindingObserver` monitors `AppLifecycleState` and automatically pauses/flags the session if the user leaves the app during active focus.
- **App Restart Recovery:** Active timer state is persisted locally via `shared_preferences` so interrupted sessions recover safely without granting unearned completion rewards.
- **Single-Device Session Lock:** Binds `activeDeviceId` in Firestore on session start to prevent concurrent multi-device XP farming.

---

## 🏗️ Architecture & Folder Structure
The project follows clean Separation of Concerns across UI, state management, services, and data models:

```text
lib/
├── models/          # Data models (User, StudySession, Place, Review)
├── providers/       # State management (AuthProvider, TimerProvider, PlacesProvider)
├── screens/         # App screens (Splash, Auth, Home, Focus Timer, Nearby Places, Place Details, Favourites, Progress, Admin Reviews)
├── services/        # Firebase Auth, Firestore, Location, Places API & Anti-Cheat services
├── utils/           # Haversine formula, Material 3 HCI themes, constants
├── widgets/         # Reusable UI components, charts, Lottie wrappers, error/empty state views
└── main.dart        # App entry point & dependency injection
