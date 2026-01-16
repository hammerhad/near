# IRL App - Firestore Schema

## Collections

### `/users/{uid}`

User profile data.

```javascript
{
  name: string,           // Display name
  age: number,            // Age
  bio: string?,           // Optional bio (max 150 chars)
  photoUrl: string?,      // Profile photo URL (Firebase Storage)
  email: string?,         // Email from auth
  profileComplete: boolean, // Whether onboarding is complete
  createdAt: timestamp,
  updatedAt: timestamp
}
```

#### Subcollections

**`/users/{uid}/sentSignals/{toUid}`**
Tracks users we've sent signals to (prevents re-sending).

```javascript
{
  sentAt: timestamp
}
```

**`/users/{uid}/blocked/{blockedUid}`**
Blocked users list.

```javascript
{
  blockedAt: timestamp
}
```

---

### `/presence/{uid}`

Real-time presence and location data. **Auto-expires after 45 seconds of inactivity.**

```javascript
{
  lat: number,              // Latitude (high precision)
  lng: number,              // Longitude (high precision)
  geohash: string,          // Geohash for range queries (precision 8)
  lastActiveAt: timestamp,  // Server timestamp - updated every 3 seconds
  visibilityBoostUntil: timestamp?, // Premium boost expiry
  profileSnapshot: {        // Denormalized profile for fast reads
    name: string,
    age: number,
    photoUrl: string?
  }
}
```

**Indexing Requirements:**
- Composite index on `geohash` for range queries
- Single field index on `lastActiveAt`

**Query Pattern:**
```javascript
// Get nearby users using geohash range
presence
  .where('geohash', '>=', geohashStart)
  .where('geohash', '<', geohashEnd)
```

---

### `/signals/{signalId}`

Sent signals between users.

```javascript
{
  fromUid: string,          // Sender UID
  toUid: string,            // Receiver UID
  status: string,           // "pending" | "accepted" | "ignored"
  memeId: string?,          // Attached audio meme ID
  scheduledFor: timestamp?, // For delayed sends (premium)
  senderProfile: {          // Denormalized sender profile
    name: string,
    age: number,
    photoUrl: string?
  },
  createdAt: timestamp,
  respondedAt: timestamp?
}
```

**Indexing Requirements:**
- Composite index: `toUid` + `status` + `createdAt` (descending)

**Query Pattern:**
```javascript
// Get incoming pending signals
signals
  .where('toUid', '==', currentUid)
  .where('status', '==', 'pending')
  .orderBy('createdAt', 'desc')
```

---

### `/matches/{matchId}`

Matched users. `matchId` format: `{uid1}_{uid2}` (alphabetically sorted).

```javascript
{
  participants: string[],   // Array of 2 UIDs
  createdAt: timestamp,
  lastMessage: string?,     // Preview text
  lastMessageAt: timestamp?,
  lastSenderId: string?
}
```

**Indexing Requirements:**
- Array-contains index on `participants`
- Composite index: `participants` (array-contains) + `createdAt` (descending)

**Query Pattern:**
```javascript
// Get user's matches
matches
  .where('participants', 'array-contains', currentUid)
  .orderBy('createdAt', 'desc')
```

#### Subcollections

**`/matches/{matchId}/messages/{messageId}`**

```javascript
{
  senderId: string,
  text: string?,            // For text messages
  memeId: string?,          // For meme messages
  type: string,             // "text" | "meme"
  createdAt: timestamp
}
```

---

### `/audioMemes/{memeId}`

Pre-designed audio memes (managed by admin).

```javascript
{
  id: string,
  title: string,
  category: string,         // "Answer" | "Deflect" | "Playful" | "Dramatic"
  audioUrl: string,         // Firebase Storage URL
  durationMs: number,
  isPremium: boolean,
  order: number             // For sorting
}
```

---

## Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Users collection
    match /users/{uid} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == uid;

      match /sentSignals/{toUid} {
        allow read, write: if request.auth.uid == uid;
      }

      match /blocked/{blockedUid} {
        allow read, write: if request.auth.uid == uid;
      }
    }

    // Presence collection
    match /presence/{uid} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == uid;
    }

    // Signals collection
    match /signals/{signalId} {
      allow read: if request.auth != null &&
        (resource.data.fromUid == request.auth.uid ||
         resource.data.toUid == request.auth.uid);
      allow create: if request.auth != null &&
        request.resource.data.fromUid == request.auth.uid;
      allow update: if request.auth != null &&
        resource.data.toUid == request.auth.uid;
    }

    // Matches collection
    match /matches/{matchId} {
      allow read: if request.auth != null &&
        request.auth.uid in resource.data.participants;
      allow create: if request.auth != null;
      allow update: if request.auth != null &&
        request.auth.uid in resource.data.participants;

      match /messages/{messageId} {
        allow read: if request.auth != null &&
          request.auth.uid in get(/databases/$(database)/documents/matches/$(matchId)).data.participants;
        allow create: if request.auth != null &&
          request.auth.uid in get(/databases/$(database)/documents/matches/$(matchId)).data.participants &&
          request.resource.data.senderId == request.auth.uid;
      }
    }

    // Audio memes - read only for authenticated users
    match /audioMemes/{memeId} {
      allow read: if request.auth != null;
    }
  }
}
```

---

## Required Indexes

Create these composite indexes in Firebase Console:

### 1. Presence Geohash Range Query
- Collection: `presence`
- Fields: `geohash` (Ascending)

### 2. Incoming Signals
- Collection: `signals`
- Fields:
  - `toUid` (Ascending)
  - `status` (Ascending)
  - `createdAt` (Descending)

### 3. User Matches
- Collection: `matches`
- Fields:
  - `participants` (Array contains)
  - `createdAt` (Descending)

### 4. Chat Messages
- Collection: `matches/{matchId}/messages`
- Fields: `createdAt` (Ascending)

---

## Data Lifecycle

### Presence Cleanup

Users are considered **active** only if:
- `lastActiveAt` >= `now - 45 seconds`

Implement a Cloud Function to clean up stale presence documents:

```javascript
// Scheduled function - runs every minute
exports.cleanupStalePresence = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async (context) => {
    const cutoff = admin.firestore.Timestamp.fromDate(
      new Date(Date.now() - 60 * 1000) // 60 seconds
    );

    const stale = await admin.firestore()
      .collection('presence')
      .where('lastActiveAt', '<', cutoff)
      .get();

    const batch = admin.firestore().batch();
    stale.docs.forEach(doc => batch.delete(doc.ref));
    await batch.commit();
  });
```

### Scheduled Signals

For delayed send feature, implement a Cloud Function:

```javascript
// Scheduled function - runs every minute
exports.processScheduledSignals = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();

    const scheduled = await admin.firestore()
      .collection('signals')
      .where('status', '==', 'pending')
      .where('scheduledFor', '<=', now)
      .get();

    // Process each scheduled signal...
  });
```
