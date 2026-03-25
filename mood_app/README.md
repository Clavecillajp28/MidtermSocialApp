# 📱 Mood-Based Posting App

A Flutter social media app where users post based on their mood (Happy, Rant, Motivation), with anonymous mode and 24-hour auto-delete support. Built with Firebase.

---

## 📁 Project Structure

```
mood_posting_app/
├── lib/
│   ├── main.dart                          ← App entry point + Firebase init + Auth routing
│   ├── firebase_options.dart              ← ⚠️ Generate this with: flutterfire configure
│   │
│   ├── theme/
│   │   └── app_theme.dart                 ← All colors, gradients, text styles, ThemeData
│   │
│   ├── models/
│   │   ├── user_model.dart                ← User data class + Firestore serialization
│   │   └── post_model.dart                ← Post + Comment data classes
│   │
│   ├── services/
│   │   ├── auth_service.dart              ← Sign Up / Sign In / Sign Out
│   │   ├── post_service.dart              ← CRUD for posts + comments + repost + react
│   │   └── user_service.dart              ← User profile, search, follow/unfollow
│   │
│   ├── widgets/
│   │   └── app_widgets.dart               ← GradientButton, PostCard, MoodChip, UserAvatar
│   │
│   └── screens/
│       ├── main_shell.dart                ← Bottom nav shell (Home/Search/Create/Profile)
│       ├── auth/
│       │   ├── login_screen.dart          ← Sign In screen
│       │   └── signup_screen.dart         ← Create Account screen
│       ├── home/
│       │   └── home_screen.dart           ← Mood Feed with real-time stream + mood filter tabs
│       ├── search/
│       │   └── search_screen.dart         ← Find Friends: search + My Circle + Suggestions
│       ├── create/
│       │   └── create_post_screen.dart    ← Create Post: text, image, mood, anonymous, 24h
│       ├── profile/
│       │   └── profile_screen.dart        ← Profile: avatar, stats, user's posts
│       └── comments/
│           └── comments_sheet.dart        ← Comments bottom sheet (modal)
│
├── android/
│   ├── build.gradle                       ← Project-level: adds google-services classpath
│   └── app/
│       ├── build.gradle                   ← App-level: applicationId, minSdk 21, Firebase BoM
│       ├── google-services.json           ← ⚠️ Download from Firebase Console (NOT included)
│       └── src/main/
│           └── AndroidManifest.xml        ← INTERNET + image picker permissions
│
├── firestore.rules                        ← Firestore security rules (deploy to Firebase)
└── pubspec.yaml                           ← All dependencies
```

---

## 🔥 Firestore Database Structure

```
Firestore
├── users/                          Collection
│   └── {uid}/                      Document (ID = Firebase Auth UID)
│       ├── username: string
│       ├── email: string
│       ├── bio: string
│       ├── photoUrl: string
│       ├── postsCount: number
│       ├── totalReacts: number
│       └── circle: string[]        (array of UIDs this user follows)
│
└── posts/                          Collection
    └── {postId}/                   Document (auto-generated ID)
        ├── authorUid: string
        ├── authorUsername: string
        ├── authorPhotoUrl: string
        ├── content: string
        ├── mood: "Happy" | "Rant" | "Motivation"
        ├── imageUrl: string
        ├── isAnonymous: boolean
        ├── autoDelete24h: boolean
        ├── reactCount: number
        ├── commentCount: number
        ├── repostCount: number
        ├── isRepost: boolean
        ├── originalPostId: string
        ├── createdAt: timestamp
        └── comments/               Sub-collection
            └── {commentId}/        Document
                ├── authorUid: string
                ├── authorUsername: string
                ├── authorPhotoUrl: string
                ├── text: string
                └── createdAt: timestamp
```

---

## 🚀 Setup Instructions

### Step 1 — Flutter & Android Studio

Make sure you have Flutter installed and Android Studio set up with an emulator or physical device.

```bash
flutter --version    # Should be 3.x or higher
```

### Step 2 — Create a Firebase Project

1. Go to [https://console.firebase.google.com](https://console.firebase.google.com)
2. Click **Add project** → name it (e.g., "mood-posting-app")
3. Disable Google Analytics (optional) → **Create project**

### Step 3 — Enable Firebase Services

In the Firebase Console, enable these for your project:

| Service | Location | Action |
|---|---|---|
| **Authentication** | Build → Authentication → Get Started | Enable **Email/Password** |
| **Firestore** | Build → Firestore Database → Create database | Start in **test mode** (then add rules) |
| **Storage** | Build → Storage → Get started | Start in **test mode** |

### Step 4 — Add Your Android App to Firebase

1. In Firebase Console → Project Overview → **Add app** → Android icon
2. Enter your **Android package name** (must match `applicationId` in `android/app/build.gradle`)
   - Default: `com.example.mood_posting_app`
   - Recommended: Change to something like `com.yourname.moodposting`
3. Download **`google-services.json`**
4. Place it at: `android/app/google-services.json`

### Step 5 — Generate `firebase_options.dart`

```bash
# Install FlutterFire CLI (once)
dart pub global activate flutterfire_cli

# In your project root:
flutterfire configure
```

This replaces the placeholder `lib/firebase_options.dart` with your real Firebase config.

### Step 6 — Install Dependencies

```bash
flutter pub get
```

### Step 7 — Run the App

```bash
flutter run
```

### Step 8 — Deploy Firestore Security Rules

In the Firebase Console → Firestore → **Rules** tab, paste the contents of `firestore.rules`.

Or via CLI:
```bash
npm install -g firebase-tools
firebase login
firebase init firestore
firebase deploy --only firestore:rules
```

---

## 🎨 App Screens Overview

| Screen | File | Description |
|---|---|---|
| Login | `auth/login_screen.dart` | Email + password sign in |
| Sign Up | `auth/signup_screen.dart` | Username + email + password registration |
| Feed | `home/home_screen.dart` | Real-time post feed, mood filter tabs |
| Find Friends | `search/search_screen.dart` | Search users, My Circle, Suggested Users |
| Create Post | `create/create_post_screen.dart` | Text, image, mood selector, anonymous, 24h |
| Profile | `profile/profile_screen.dart` | Avatar, stats, your posts, edit profile |
| Comments | `comments/comments_sheet.dart` | Modal bottom sheet for viewing + adding comments |

---

## 🔧 Customization Guide

### Change App Name
- `pubspec.yaml` → `name:`
- `android/app/src/main/AndroidManifest.xml` → `android:label`

### Change Package Name
- `android/app/build.gradle` → `applicationId` and `namespace`
- Re-register in Firebase Console with the new package name

### Add More Moods
In `lib/theme/app_theme.dart`, add to `moodColor()` and `moodEmoji()`.
In `lib/screens/create/create_post_screen.dart`, add to the `_moods` list.
In `lib/screens/home/home_screen.dart`, add to the `_moodTabs` list.

### Enable Notifications (future)
Add `firebase_messaging` package and handle `onMessage` callbacks.

---

## ⚠️ Known Limitations & TODO

- **24-hour auto-delete** stores an `expiresAt` field but actual deletion requires a **Firebase Cloud Function** (scheduled trigger). The client filters these out by checking expiry locally.
- **Search** uses Firestore prefix queries (limited). For full-text search, integrate **Algolia** or **Typesense**.
- **Reactions** are a simple increment. To prevent double-reacting, store reactions in a sub-collection and check before incrementing.
- **Profile stats** (`totalReacts`) should be updated via Cloud Functions for accuracy.
- **Pagination** is not yet implemented (feed is capped at 50 posts).

---

## 📦 Dependencies

| Package | Purpose |
|---|---|
| `firebase_core` | Firebase initialization |
| `firebase_auth` | User authentication |
| `cloud_firestore` | Database (posts, users, comments) |
| `firebase_storage` | Image uploads |
| `provider` | State management (ready to use) |
| `cached_network_image` | Efficient image loading |
| `image_picker` | Pick images from gallery/camera |
| `timeago` | "2 minutes ago" timestamps |
| `google_fonts` | Poppins font |
| `uuid` | Unique IDs for posts |
