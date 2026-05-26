# TradePro Academy — Secure Trading Course App

A full-stack Flutter mobile application for hosting and streaming premium trading courses, with hardware-level device binding, screen recording protection, and a complete Admin control panel.

---

## Project Structure

```
trading_course_app/
├── lib/
│   ├── main.dart                        # Entry point + splash gate
│   ├── utils/
│   │   ├── app_constants.dart           # API URLs, storage keys
│   │   └── app_theme.dart               # Dark trading aesthetic theme
│   ├── models/
│   │   ├── user_model.dart
│   │   └── course_model.dart            # Course + Lesson models
│   ├── services/
│   │   ├── auth_service.dart            # Login, session restore, device ID
│   │   ├── course_service.dart          # Course API calls
│   │   ├── admin_service.dart           # Admin API calls
│   │   └── security_service.dart        # FLAG_SECURE + iOS channel
│   ├── screens/
│   │   ├── auth/login_screen.dart
│   │   ├── main_shell.dart              # Bottom nav shell
│   │   ├── home/home_screen.dart
│   │   ├── courses/
│   │   │   ├── all_courses_screen.dart
│   │   │   ├── my_courses_screen.dart
│   │   │   ├── course_detail_screen.dart
│   │   │   └── video_player_screen.dart # Secure player + watermark
│   │   ├── profile/profile_screen.dart
│   │   └── admin/
│   │       ├── admin_dashboard_screen.dart
│   │       ├── admin_users_screen.dart
│   │       └── admin_courses_screen.dart
│   └── widgets/
│       ├── course_card.dart
│       ├── loading_shimmer.dart
│       └── stat_chip.dart
├── ios/Runner/AppDelegate.swift          # iOS screen recording block
├── android/app/src/main/
│   └── AndroidManifest.xml
├── pubspec.yaml
└── backend/
    ├── server.js
    ├── package.json
    ├── .env.example
    ├── models/
    │   ├── User.js
    │   └── Course.js
    ├── middleware/auth.js
    └── routes/
        ├── auth.js                      # Login + device binding
        ├── courses.js
        └── admin.js
```

---

## Security Features

| Feature | Implementation |
|---|---|
| **Device Binding** | On first login, device ANDROID_ID / identifierForVendor is saved to MongoDB. Subsequent logins from a different device return HTTP 403. |
| **Screen Protection (Android)** | `flutter_windowmanager` sets `FLAG_SECURE` on the window — prevents screenshots and screen recording system-wide while on video screens. |
| **Screen Protection (iOS)** | Native `AppDelegate.swift` uses `UITextField.isSecureTextEntry` trick to prevent screen capture. Observes `UIScreen.capturedDidChangeNotification` to hide the window if recording starts. |
| **Dynamic Watermark** | User's email displayed as a low-opacity floating overlay on the video player. Repositions randomly every 8 seconds to deter external camera filming. |
| **Video Streaming Only** | YouTube videos played via `youtube_player_flutter` — no local download or caching. |
| **JWT Auth** | All API routes protected with Bearer tokens stored in `flutter_secure_storage` (iOS Keychain / Android Keystore). |
| **Brute Force Protection** | Login endpoint rate-limited to 10 requests per 15 minutes via `express-rate-limit`. |

---

## Setup Guide

### 1. Backend (Node.js)

```bash
cd backend
npm install
cp .env.example .env
# Edit .env with your MongoDB URI and JWT secret
npm start
```

**Required .env values:**
```
MONGODB_URI=mongodb+srv://...
JWT_SECRET=your_long_random_secret
ADMIN_EMAIL=sabbirnickinfo@gmail.com
ADMIN_PASSWORD=@Demo123
```

The admin account is auto-created on first server start.

**Deploy options:** Railway, Render, Heroku, or any VPS. Update `AppConstants.baseUrl` in the Flutter app to point to your deployed URL.

---

### 2. Flutter App

#### Install dependencies
```bash
flutter pub get
```

#### Configure backend URL
Edit `lib/utils/app_constants.dart`:
```dart
static const String baseUrl = 'https://YOUR-BACKEND-URL.com/api';
```

#### Download fonts
Add these fonts to `assets/fonts/`:
- `Sora-Bold.ttf`, `Sora-SemiBold.ttf` — [Google Fonts: Sora](https://fonts.google.com/specimen/Sora)
- `DMSans-Regular.ttf`, `DMSans-Medium.ttf` — [Google Fonts: DM Sans](https://fonts.google.com/specimen/DM+Sans)

Or switch `pubspec.yaml` to use `google_fonts` package directly (already included).

#### Run
```bash
# Android
flutter run --release

# iOS
flutter run --release
```

---

### 3. iOS Setup

The `AppDelegate.swift` replaces the default one — it registers the `com.tradepro.academy/screen_protection` Method Channel and handles:
- Enabling secure mode during video playback
- Hiding the window if screen recording is detected mid-session

No additional native configuration needed.

---

## API Reference

### Auth
| Method | Endpoint | Description |
|---|---|---|
| POST | `/api/auth/login` | Login with email, password, deviceId |
| GET | `/api/auth/me` | Validate token, refresh user data |

### Courses
| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/courses` | All published courses |
| GET | `/api/courses/mine` | Only user's assigned courses |
| GET | `/api/courses/:id` | Single course (lessons hidden if no access) |

### Admin (requires `isAdmin: true`)
| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/admin/users` | List all users |
| POST | `/api/admin/users` | Create user |
| DELETE | `/api/admin/users/:id` | Delete user |
| PATCH | `/api/admin/users/:id/reset-device` | Clear device binding |
| POST | `/api/admin/users/:id/assign-course` | Assign course |
| DELETE | `/api/admin/users/:id/assign-course/:courseId` | Revoke course |
| POST | `/api/admin/courses` | Create course |
| PUT | `/api/admin/courses/:id` | Update course |
| DELETE | `/api/admin/courses/:id` | Delete course |
| POST | `/api/admin/courses/:id/lessons` | Add lesson |
| DELETE | `/api/admin/courses/:id/lessons/:lessonId` | Delete lesson |

---

## Admin Credentials (Default)
```
Email:    sabbirnickinfo@gmail.com
Password: @Demo123
```
Change via the `.env` file before deploying to production.

---

## YouTube Video Setup

1. Upload course videos to YouTube as **Unlisted** (not Public, not Private).
2. Copy the video URL or ID (e.g. `dQw4w9WgXcQ` or `https://youtu.be/dQw4w9WgXcQ`).
3. Paste into the lesson's "YouTube URL / Video ID" field in the Admin panel.

> **Note:** YouTube unlisted videos are not indexed by search engines, but anyone with the link can watch them. For maximum protection, use **Vimeo** with domain restriction (Option B from your spec) or move to AWS S3 + HLS (Option C).

---

## Future Enhancements
- Push notifications (FCM) for new course assignments
- Progress tracking per lesson
- Offline certificate generation
- Vimeo or S3+HLS migration for stronger video DRM
- Two-factor authentication
