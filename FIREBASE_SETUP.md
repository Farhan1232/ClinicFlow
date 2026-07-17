# Firebase Setup Guide — ClinicFlow

This guide lets a clinic owner or developer host their **own** Firebase backend.
Everything here runs on the **free Spark plan** — no billing required.

> ClinicFlow is a real Firebase app: it needs a Firebase project to run. This
> is a one-time setup; after it, the app just works.

---

## 0. Prerequisites

- A Google account
- Flutter installed (`flutter --version`)
- The FlutterFire CLI:
  ```bash
  dart pub global activate flutterfire_cli
  ```

---

## 1. Create the Firebase project

1. Go to <https://console.firebase.google.com> → **Add project**.
2. Name it e.g. `clinicflow` (Analytics optional). Create.
3. Stay on the **Spark (free)** plan — this project needs nothing else.

---

## 2. Attach the project to the app (recommended: FlutterFire CLI)

From the project root:

```bash
flutterfire configure
```

- Select your Firebase project.
- Select the **Android** platform.
- Use the Android application id: **`com.clinicflow.clinicflow`**

This regenerates two files with your **real** values, replacing the placeholders
shipped in the repo:

- `lib/firebase_options.dart`
- `android/app/google-services.json`

> Prefer manual? In the console: **Project settings → Your apps → Add app →
> Android**, package `com.clinicflow.clinicflow`, download `google-services.json`
> into `android/app/`, and fill `lib/firebase_options.dart` from the same values.

---

## 3. Enable Authentication

1. Firebase console → **Build → Authentication → Get started**.
2. **Sign-in method → Email/Password → Enable → Save.**

There is no public sign-up in the app (PRD §7) — you create staff accounts
manually (next step) or from the in-app **Admin → Staff Accounts** screen.

### Create the initial staff users

For each staff member, add an Authentication user (console → Authentication →
Users → Add user), note its **UID**, then create a matching `users/{uid}`
document in step 4.

Suggested starting accounts (any passwords ≥ 6 chars):

| Email | Role |
|-------|------|
| `admin@clinicflow.app` | admin |
| `reception@clinicflow.app` | receptionist |
| `mehta@clinicflow.app` | doctor (→ `doc_mehta`) |

> Tip: create the **admin** first, then use the in-app Admin panel to add
> receptionists and doctors — it wires the `users` + `doctors` docs for you.

---

## 4. Create the Firestore database

1. Console → **Build → Firestore Database → Create database**.
2. Start in **production mode**, pick your region.
3. **Rules** tab → paste the contents of [`firebase/firestore.rules`](firebase/firestore.rules) → **Publish**.

### Seed sample data

Use [`firebase/firestore_seed.json`](firebase/firestore_seed.json) as your guide
and create the documents below (console, or a script). **Set every `date` and
`settings/_meta.lastResetDate` to today** so the seeded tokens show in the live
queue.

Match each `users/{uid}` document id to the **Auth UID** you created in step 3.

---

## Firestore data model

```
users/{uid}
  name: string
  email: string
  role: "receptionist" | "doctor" | "admin"
  doctorId: string?        // for doctor accounts → doctors/{id}

doctors/{doctorId}
  name: string
  specialty: string
  availabilityStatus: "available" | "onBreak" | "inConsultation" | "offline"
  lastManualStatus:  "available" | "onBreak"

tokens/{tokenId}
  tokenNumber: number       // 1 → shown as "D-001"
  patientName: string
  phone: string
  doctorId: string
  doctorName: string        // denormalised for display
  status: "waiting" | "called" | "inConsultation" | "completed"
        | "skipped" | "noShow" | "cancelled"
  createdAt: timestamp
  date: string              // "YYYY-MM-DD" bucket for the day
  skipCount: number         // 0,1,2 → drives Skip → No Show
  calledAt: timestamp?
  completedAt: timestamp?

settings/clinic
  clinicName: string
  averageConsultationMinutes: number   // drives estimated-wait

settings/_meta               // internal: daily reset + token counter
  lastResetDate: string      // "YYYY-MM-DD"
  counter: number            // last issued token number today

history/{date}/tokens/{tokenId}   // archived copy written at daily reset
```

### How key rules are enforced

- **Unique token numbers** — `createToken` runs a Firestore **transaction** on
  `settings/_meta.counter`, so concurrent receptionists never collide (PRD §8).
- **Daily reset without Cloud Functions** — on first launch each day the app
  archives the previous day's `tokens` into `history/{date}`, resets the counter
  to 0, and sets `lastResetDate` (guarded by a transaction so two devices don't
  both run it). Runs on the free Spark plan (PRD §14).
- **Duplicate phone** — blocked when an active token exists for that phone today.

---

## 5. Run against Firebase

```bash
flutter run                 # on a connected Android device / emulator
# release APK:
flutter build apk --release
```

Sign in with a staff account you created. Patients use **Check My Queue Status**
(no login).

---

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Build fails on `google-services.json` | Make sure the real file is in `android/app/` and its `package_name` is `com.clinicflow.clinicflow`. |
| "No staff profile found" after login | The Auth user has no matching `users/{uid}` document — create it (step 4). |
| Login works but no data | Check the seeded `tokens.date` equals today, and rules are published. |
| Permission denied on writes | Confirm the signed-in user's `users/{uid}.role` is set. |
| App can't reach Firebase | Verify `google-services.json` + `lib/firebase_options.dart` match your project, and the device has internet. |
