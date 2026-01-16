# IRL - Hyper-Local Real-Time Connection App

A Flutter-based proximity dating/connection app that only works when users are physically close (20-25 meters).

## Overview

IRL is a "moment connector" - not a scrolling feed app, not habit-based. It shows you who's nearby right now, in real-time, and lets you send signals to connect.

### Core Features

- **Real-time proximity detection** - See people within 20-25 meters
- **No history** - Users appear/disappear based on real-time presence
- **Signal system** - Send interest signals, match when mutual
- **Audio memes** - Pre-designed voice clips for playful communication
- **Premium features** - Delayed send, priority visibility

## Tech Stack

- **Flutter** (latest stable) - Single codebase for iOS + Android
- **Riverpod** - State management
- **Firebase** - Auth, Firestore, Storage
- **Geolocator** - Foreground location tracking
- **just_audio** - Audio playback

## Getting Started

See [docs/SETUP.md](docs/SETUP.md) for detailed setup instructions.

### Quick Start

```bash
# Install dependencies
flutter pub get

# Generate code
flutter pub run build_runner build

# Run the app
flutter run
```

## Project Structure

```
lib/
├── core/           # Theme, animations, reusable widgets
├── features/       # Feature modules (auth, profile, nearby, etc.)
├── services/       # Firebase, location, presence services
└── routing/        # App navigation
```

## Database Schema

See [docs/FIRESTORE_SCHEMA.md](docs/FIRESTORE_SCHEMA.md) for the complete Firestore schema and security rules.

## Key Product Rules

1. Radius is **strictly 20-25 meters**
2. Only users within radius **AND active right now** are visible
3. No history, no "recently seen", no "last seen"
4. No background location tracking
5. If you send a signal, that person disappears from your list
6. Chat unlocks **only after match**

## Design Philosophy

- Gen-Z premium aesthetic
- Extremely smooth, intentional animations
- Custom loaders (no default spinners)
- Clean typography with soft shadows
- Dark mode supported

## License

Proprietary - All rights reserved
