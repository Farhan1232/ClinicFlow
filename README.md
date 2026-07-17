<p align="center">
  <img src="docs/banner.png" alt="ClinicFlow — Smart Queue. Better Care." width="100%">
</p>

<h1 align="center">ClinicFlow</h1>

<p align="center">
  <b>A multi-role Flutter + Firebase app that digitises the walk-in patient queue for small clinics.</b><br>
  One shared, real-time queue — visible to the receptionist, doctor, admin, and patient at the same time.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white" alt="Dart">
  <img src="https://img.shields.io/badge/Firebase-Auth%20%2B%20Firestore-FFCA28?logo=firebase&logoColor=black" alt="Firebase">
  <img src="https://img.shields.io/badge/State-Riverpod-4C51BF" alt="Riverpod">
  <img src="https://img.shields.io/badge/UI-Material%203-757CE8" alt="Material 3">
  <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" alt="Android">
</p>

---

## 📖 Overview

Small clinics still run walk-in queues on paper tokens and by shouting out names.
**ClinicFlow** replaces that with a single, live digital queue synced in real time
across every screen — so the receptionist, the doctor, and the patient always see
the same source of truth.

It is intentionally a **single-workflow** app — not a hospital ERP, EMR, appointment,
or billing system.

## 🖼️ UI Design

The interface follows a clean, premium Material 3 design (indigo → violet), optimised
for phones and tablets.

<p align="center">
  <img src="docs/ui-preview.png" alt="ClinicFlow UI design — login, reception dashboard, doctor dashboard, patient status, queue management" width="100%">
</p>

## ✨ Features

| Area | What's included |
|------|-----------------|
| 🔐 **Auth** | Email/password staff login. No self sign-up — the Admin creates accounts. Role decides which dashboard loads. |
| 🎟️ **Token generation** | Global daily sequence `D-001, D-002…`, allocated in a Firestore transaction (no duplicate numbers, even with two receptionists), plus a duplicate-phone guard. |
| ⚡ **Real-time queue** | Cloud Firestore live listeners — every screen updates instantly. |
| 🔄 **Queue lifecycle** | Waiting → Called → In Consultation → Completed, plus Skip → No Show and Recall. |
| 🩺 **Doctor controls** | Next / Skip / Recall / Complete, scoped to that doctor; Available / On Break with auto In-Consultation. |
| 🖥️ **Reception** | Live dashboard (today's tokens, waiting, completed, avg wait, doctor status), New Token, searchable/filterable queue, edit-while-waiting, cancel, restore. |
| 📱 **Patient (no login)** | Lookup by token or mobile number; live position, estimated wait, current-serving token; multi-match picker for shared phones. |
| 🛠️ **Admin** | Create/manage staff accounts and a simple daily report. |
| 🌙 **Daily reset** | Automatic on the first app open of a new day (no paid Cloud Functions) — archives the day and restarts at D-001. |
| 📶 **Robustness** | Offline banner, friendly empty states, live-recalculated wait times. |

## 👥 Roles

| Role | Login | Key actions |
|------|:-----:|-------------|
| **Receptionist** | ✅ | Register patient, generate token, edit (while waiting), cancel, restore, search/filter the queue |
| **Doctor** | ✅ | View current & next patient (own queue), Next / Skip / Recall / Complete, set availability |
| **Admin** | ✅ | Create/manage doctor & receptionist accounts, view daily report |
| **Patient** | ❌ | Look up live status by token or mobile number (read-only) |

## 🧱 Tech stack

- **Flutter** (Android) · **Material 3** · **Inter** typeface
- **Firebase Authentication** (email/password) + **Cloud Firestore** (real-time)
- **Riverpod** for state management · **go_router** for role-based routing
- Runs entirely on the **Firebase Spark (free) plan** — no paid services
- Bundled **Lucide** icon font (no external icon packages)

## 🚀 Getting started

> ClinicFlow is a real Firebase app, so it needs a Firebase project to run.
> This is a one-time setup — full walkthrough in **[FIREBASE_SETUP.md](FIREBASE_SETUP.md)**.

```bash
# 1) Install dependencies
flutter pub get

# 2) Add your Firebase config (git-ignored — you supply your own):
#    - copy lib/firebase_options.dart.example      -> lib/firebase_options.dart
#    - copy android/app/google-services.json.example -> android/app/google-services.json
#    …then fill in your project's values, or simply run:
flutterfire configure

# 3) Run on a connected Android device / emulator
flutter run

# 4) Build a release APK
flutter build apk --release
```

In the Firebase console you'll also: enable **Email/Password** auth, create the
**Firestore** database and publish [`firebase/firestore.rules`](firebase/firestore.rules),
and create your first **admin** account. See the setup guide for exact steps and the
sample seed data in [`firebase/firestore_seed.json`](firebase/firestore_seed.json).

## 🏗️ Architecture

```
lib/
├── main.dart                  # entry; initialises Firebase
├── app.dart                   # MaterialApp.router + daily-reset trigger
├── core/                      # config, theme, icons, router, utils
├── data/
│   ├── models/                # QueueToken, Doctor, AppUser, settings + enums
│   └── repositories/
│       ├── queue_logic.dart            # PURE queue state machine (unit-tested)
│       ├── firestore_queue_repository.dart
│       └── firebase_auth_repository.dart
├── providers/                 # Riverpod providers
├── widgets/                   # reusable UI (StatCard, StatusBadge, QueueList, AppShell…)
└── screens/                   # splash, auth, reception, doctor, admin, patient
```

The queue **state machine lives in one pure, backend-independent file**
(`queue_logic.dart`), so the transition rules are consistent and testable in isolation.

## ✅ Tests

```bash
flutter test
```

`test/queue_logic_test.dart` covers the state machine and derivations — Next
promotion rules, Skip → Skipped → No Show, estimated wait, and patient position.

## 🗄️ Database structure

Full collection/field reference is in
**[FIREBASE_SETUP.md](FIREBASE_SETUP.md#firestore-data-model)**; security rules in
[`firebase/firestore.rules`](firebase/firestore.rules).

---

<p align="center"><sub>Built with Flutter &amp; Firebase.</sub></p>
