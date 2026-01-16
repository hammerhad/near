# IRL App - Setup Guide

## Prerequisites

- Flutter SDK (latest stable, >=3.2.0)
- Dart SDK (>=3.2.0)
- Xcode (for iOS)
- Android Studio (for Android)
- Firebase CLI
- A Firebase project

## Firebase Setup

### 1. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Create a new project named "irl-app" (or your preferred name)
3. Enable Google Analytics (optional)

### 2. Enable Authentication

1. Go to Authentication → Sign-in method
2. Enable the following providers:
   - **Google** - Configure with your app's SHA-1 fingerprint
   - **Apple** - Requires Apple Developer account, configure Sign in with Apple
   - **Phone** (optional)

### 3. Create Firestore Database

1. Go to Firestore Database
2. Create database in **production mode**
3. Choose a region close to your users
4. Deploy security rules from `docs/FIRESTORE_SCHEMA.md`
5. Create required indexes (see schema doc)

### 4. Enable Storage

1. Go to Storage
2. Create default bucket
3. Set rules:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{uid}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == uid;
    }
    match /chats/{matchId}/{allPaths=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 5. Configure Flutter App

#### Install FlutterFire CLI

```bash
dart pub global activate flutterfire_cli
```

#### Configure Firebase

```bash
flutterfire configure --project=YOUR_PROJECT_ID
```

This generates `lib/services/firebase/firebase_options.dart` automatically.

#### iOS Configuration

1. Open `ios/Runner.xcworkspace` in Xcode
2. Add `GoogleService-Info.plist` to Runner target
3. Update `Info.plist` with URL schemes for Google Sign-In
4. Configure Sign in with Apple capability
5. Update bundle identifier

**Info.plist additions:**

```xml
<!-- Google Sign In -->
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
    </array>
  </dict>
</array>

<!-- Location Permission -->
<key>NSLocationWhenInUseUsageDescription</key>
<string>IRL needs your location to show you people nearby</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>IRL needs your location to show you people nearby</string>
```

#### Android Configuration

1. Add `google-services.json` to `android/app/`
2. Update `android/build.gradle`:

```gradle
dependencies {
    classpath 'com.google.gms:google-services:4.4.0'
}
```

3. Update `android/app/build.gradle`:

```gradle
apply plugin: 'com.google.gms.google-services'

android {
    defaultConfig {
        minSdkVersion 23  // Required for location
    }
}
```

4. Add permissions to `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.INTERNET" />
```

### 6. Deploy Cloud Functions (Optional)

For production, deploy these Cloud Functions:

```bash
cd functions
npm install
firebase deploy --only functions
```

Required functions:
- `cleanupStalePresence` - Removes inactive presence docs
- `processScheduledSignals` - Processes delayed send signals

## Running the App

### Install Dependencies

```bash
flutter pub get
```

### Generate Code (Freezed/Riverpod)

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Run on iOS

```bash
flutter run -d ios
```

### Run on Android

```bash
flutter run -d android
```

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── core/
│   ├── theme/               # App theme, colors, typography
│   ├── animations/          # Custom animations
│   ├── widgets/             # Reusable widgets
│   ├── extensions/          # Dart extensions
│   └── utils/               # Utilities (geohash, etc.)
├── features/
│   ├── auth/                # Authentication
│   ├── profile/             # User profile
│   ├── nearby/              # Nearby users (main screen)
│   ├── signals/             # Signal send/receive
│   ├── chat/                # Matches & chat
│   ├── audio_memes/         # Audio meme picker
│   └── premium/             # Paywall
├── services/
│   ├── firebase/            # Firebase services
│   ├── location/            # Location service
│   ├── presence/            # Presence service
│   ├── audio_memes/         # Audio memes API
│   └── payments/            # In-app purchases
└── routing/                 # App router
```

## Testing

### Run Unit Tests

```bash
flutter test
```

### Run Integration Tests

```bash
flutter test integration_test/
```

## Building for Release

### iOS

```bash
flutter build ios --release
```

Then archive in Xcode and upload to App Store Connect.

### Android

```bash
flutter build appbundle --release
```

Upload the `.aab` file to Google Play Console.

## Environment Variables

For production, use `--dart-define` flags:

```bash
flutter build ios --release \
  --dart-define=FIREBASE_PROJECT_ID=your-project-id
```

## Troubleshooting

### Location not updating
- Ensure location permission is granted
- Check that app is in foreground (no background tracking)
- Verify GPS is enabled on device

### Users not appearing
- Check Firestore rules allow presence reads
- Verify geohash indexes are created
- Ensure lastActiveAt is within 45 seconds

### Auth issues
- Verify SHA-1 fingerprint (Android)
- Check Apple Sign In capability (iOS)
- Ensure OAuth consent screen is configured

## Support

For issues, check the GitHub repository or contact support.
