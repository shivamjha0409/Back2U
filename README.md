# Back2U

A campus Lost & Found mobile app built with **Flutter** and **Firebase**. Students can report lost or found items, upload photos, verify ownership before handover, chat in real time, and get notified about potential matches.

---

## Features

- **Campus Authentication:** Sign up and log in with email, password, full name, and department.
- **Lost & Found Feed:** Browse active lost and found reports in real time, filtered by item category (`Phone`, `Wallet`, `Keys`, `ID card`, `Bag`, `Other`).
- **Report Items with Photos:** Post lost or found items with location, date, description, and an optional photo (supports Firebase Storage, with compressed inline image fallback when no Storage bucket is provisioned).
- **Smart Matching:** Automatically scores potential matches between lost and found reports based on category, location, title keywords, and date proximity.
- **Claim Verification:** Finders set a verification question and hidden answer; claimants submit an answer that the finder can approve or reject.
- **Real-Time Chat & Alerts:** Two-way in-app chat per item and live notifications for matches, claims, approvals, and messages.
- **Profile & History:** View your posted items, track returned item count, and sign out.

---

## Tech Stack

- **Frontend:** Flutter (`material_ui`, `image_picker`)
- **Backend:** Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`)

---

## Project Structure

```text
lib/
├── main.dart              # App entry point & auth state gate
├── auth_screen.dart       # Login and sign-up UI
├── home_shell.dart        # Bottom navigation shell & live Lost/Found feed
├── post_screen.dart       # Create lost/found item reports
├── detail_screen.dart     # Item details, smart matches, claims & item chats
├── chat_screen.dart       # Real-time 1-to-1 messaging per item
├── alerts_profile.dart    # Notifications tab & user profile
├── models.dart            # Item model & smart matching logic
└── services.dart          # Firebase Auth, Firestore, Storage & helper functions
test/
└── widget_test.dart       # Widget tests
firestore.rules            # Cloud Firestore security rules
```

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (with Android SDK configured)
- [Firebase CLI](https://firebase.google.com/docs/cli) and [FlutterFire CLI](https://firebase.flutter.dev/docs/cli/)
- A Firebase project in the [Firebase Console](https://console.firebase.google.com/)

### 1. Clone and install dependencies

```bash
git clone https://github.com/<YOUR_USERNAME>/<YOUR_REPO>.git
cd Back2U
flutter pub get
```

### 2. Configure Firebase

Because `lib/firebase_options.dart` and `android/app/google-services.json` are excluded from version control, generate them for your own Firebase project:

```bash
flutterfire configure
```

Then in the **Firebase Console**:
1. Enable **Authentication → Sign-in method → Email/Password**.
2. Create a **Cloud Firestore** database.
3. *(Optional)* Enable **Firebase Storage** if you want photos stored in a Storage bucket instead of falling back to compressed inline images in Firestore.

Deploy the Firestore rules:

```bash
firebase deploy --only firestore:rules
```

### 3. Run the app

```bash
flutter run
```

To build a release APK for Android:

```bash
flutter build apk --release
```

The generated APK will be at `build/app/outputs/flutter-apk/app-release.apk`.

---

## Checks & Tests

```bash
flutter analyze
flutter test
```
