# IRL

A hyper-local dating & connection app that only works when people are physically close (20-25 meters).

**No feeds. No scrolling. No history. No stalking.**

If someone isn't near you right now, they do not exist.

## Core Philosophy

- **Live presence only** - See who's actually here, right now
- **No history** - Gone is gone. No lurking, no stalking
- **One chance** - Send a signal. They respond or they don't. No games
- **No background tracking** - We never track you when the app is closed

## Features

### Free Users
- See nearby users (within 25m)
- Send immediate signals
- Chat with matches
- Voice memes in chat

### Premium Features
- **Delayed Send** - Schedule signals for 5, 15, or 30 minutes
- **Priority Visibility** - Stand out for 30 minutes (venue-locked)
- Credit-based system (no subscriptions)

## Tech Stack

### iOS (Primary)
- **SwiftUI** with iOS 17+ Observation framework
- **MVVM + Clean Architecture**
- Core Location for precise positioning
- Custom animations and micro-interactions

### Android
- **Jetpack Compose**
- **Hilt** for dependency injection
- Google Play Services Location
- Material 3 design system

### Backend
- **Supabase** (PostgreSQL + PostGIS)
- Real-time subscriptions for presence
- Row Level Security
- Edge functions for audio memes

## Project Structure

```
.
├── iOS/
│   └── IRL/
│       ├── App/                    # App entry point, state management
│       ├── Core/
│       │   ├── Services/          # Supabase, Location, Presence
│       │   └── Models/            # User, Signal, Message, AudioMeme
│       ├── Features/
│       │   ├── Onboarding/        # Splash, Auth flow
│       │   ├── Nearby/            # Main screen, user cards
│       │   ├── Signal/            # Send/receive signals
│       │   ├── Chat/              # Messaging, voice memes
│       │   ├── Profile/           # User profile, settings
│       │   └── Premium/           # Premium features
│       └── Design/
│           ├── Components/        # Buttons, Cards, etc.
│           ├── Styles/            # Theme, Colors, Typography
│           └── Animations/        # Transitions, effects
├── Android/
│   └── app/
│       └── src/main/java/com/irl/app/
│           ├── ui/                # Screens, Components, Theme
│           ├── data/              # Models, Repository
│           ├── domain/            # Services
│           └── di/                # Hilt modules
└── Backend/
    └── supabase/
        ├── migrations/            # Database schema
        └── functions/             # Edge functions
```

## Setup

### iOS

1. Open `iOS/IRL.xcodeproj` in Xcode 15+
2. Update Supabase credentials in `SupabaseService.swift`:
   ```swift
   static let url = URL(string: "YOUR_SUPABASE_URL")!
   static let anonKey = "YOUR_SUPABASE_ANON_KEY"
   ```
3. Build and run on device (location requires physical device)

### Android

1. Add to `local.properties`:
   ```
   SUPABASE_URL=your_supabase_url
   SUPABASE_ANON_KEY=your_supabase_key
   ```
2. Sync Gradle and run

### Backend

1. Create a Supabase project
2. Enable PostGIS extension
3. Run migrations in order:
   ```sql
   -- 001_initial_schema.sql
   -- 002_seed_audio_memes.sql
   ```
4. Enable Realtime for: `presence`, `signals`, `messages`, `conversations`

## Design Principles

### Visual Language
- Dark mode only
- Minimal, calm, confident
- No gradient overload
- Custom loading states
- Micro-interactions everywhere
- Soft blur, expensive motion

### Empty States
- Premium feeling: silence, space, calm copy
- No "invite friends" prompts
- No fake urgency

### What We Don't Build
- No scrolling feed
- No likes counter
- No streaks
- No AI features
- No passport/city browsing
- No analytics exposed to users

## Architecture

### Location Precision
- Uses `kCLLocationAccuracyBest`
- Filters locations with >20m accuracy
- Updates presence every 5 seconds
- Polls nearby users every 3 seconds

### Proximity Tiers
- **Very Close**: < 10m
- **Close**: 10-20m
- **Nearby**: 20-25m

### Signal Flow
1. User A taps User B → Signal options appear
2. User A sends signal (immediate or delayed)
3. User B disappears from User A's list
4. User B receives signal notification
5. User B accepts → Chat unlocks
6. User B ignores → Interaction dies permanently

## Requirements

- iOS 17.0+
- Android 9+ (API 28)
- Location services required
- No background tracking

## License

Proprietary - All rights reserved
