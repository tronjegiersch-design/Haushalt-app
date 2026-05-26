# HaushaltApp – Setup-Anleitung

## Voraussetzungen
- Mac mit macOS 14+
- Xcode 15+
- Node.js 20+
- Firebase CLI: `npm install -g firebase-tools`
- Apple Developer Account

---

## 1. Firebase-Projekt einrichten

1. Gehe zu [console.firebase.google.com](https://console.firebase.google.com)
2. **Neues Projekt erstellen** → Name z.B. "HaushaltApp"
3. **iOS-App hinzufügen**:
   - Bundle ID: `com.deinname.haushaltapp`
   - `GoogleService-Info.plist` herunterladen
4. In Firebase aktivieren:
   - **Authentication** → Anonym aktivieren
   - **Firestore Database** → Testmodus
   - **Cloud Functions** → Blaze-Plan erforderlich (kostenloses Kontingent reicht für den Heimgebrauch)
   - **Cloud Messaging** → automatisch

### Firestore-Regeln
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
    match /households/{householdId} {
      allow read: if request.auth.uid in resource.data.memberIds;
      allow create: if request.auth != null;
      allow update: if request.auth.uid in resource.data.memberIds;
    }
    match /requests/{requestId} {
      allow read, write: if request.auth != null
        && request.auth.uid in
           get(/databases/$(database)/documents/households/$(resource.data.householdId)).data.memberIds;
    }
  }
}
```

---

## 2. Claude API-Key einrichten (KI-Sprüche)

Die Sprüche werden von Claude (Haiku) generiert – immer einzigartig!

```bash
# Im functions/-Ordner
cd functions
npm install

# API-Key als Firebase Secret hinterlegen (wird NICHT im Code gespeichert)
firebase functions:secrets:set ANTHROPIC_API_KEY
# → Deinen Anthropic API-Key eingeben
```

API-Key erhältst du unter: [console.anthropic.com](https://console.anthropic.com)

### Cloud Functions deployen
```bash
firebase login
firebase use --add        # Wähle dein Firebase-Projekt
firebase deploy --only functions
```

---

## 3. Xcode-Projekt erstellen

1. **Xcode öffnen** → "Create a new Xcode project"
2. **iOS → App**
3. Einstellungen:
   - Product Name: `HaushaltApp`
   - Bundle Identifier: wie in Firebase angegeben
   - Interface: **SwiftUI**
   - Language: **Swift**
4. `GoogleService-Info.plist` in den App-Ordner kopieren

---

## 4. Quelldateien einfügen

Alle Swift-Dateien aus `HaushaltApp/` in dein Xcode-Projekt kopieren:

```
HaushaltApp/
├── HaushaltAppApp.swift
├── ContentView.swift
├── Models/
│   ├── TaskRequest.swift
│   └── HouseholdUser.swift
├── ViewModels/
│   ├── AuthViewModel.swift
│   └── RequestViewModel.swift
├── Services/
│   ├── FirebaseManager.swift
│   ├── NotificationService.swift
│   └── FunnySayingService.swift   ← ruft Claude API auf
└── Views/
    ├── Components/AnimeTheme.swift ← Design-System
    ├── Auth/OnboardingView.swift
    ├── Home/HomeView.swift
    ├── Home/HouseholdInfoView.swift
    ├── Request/CreateRequestView.swift
    └── Response/
        ├── ResponseView.swift
        └── FunnySayingView.swift
```

---

## 5. Firebase SDK hinzufügen

**File → Add Package Dependencies** → `https://github.com/firebase/firebase-ios-sdk`

Pakete auswählen:
- `FirebaseFirestore`
- `FirebaseAuth`
- `FirebaseMessaging`
- `FirebaseFunctions`  ← für die KI-Sprüche

---

## 6. Apple Sign-In aktivieren

**Firebase Console** → Authentication → Sign-in method → Apple aktivieren

**Xcode** → Signing & Capabilities → **+ Capability** → "Sign in with Apple"

In der Firebase Console unter Authentication → Apple muss außerdem die Bundle-ID eingetragen sein.

---

## 7. Push Notifications

Xcode → Signing & Capabilities:
- **+ Capability** → Push Notifications
- **+ Capability** → Background Modes → Remote notifications

APN-Key in Firebase Console hochladen:
- Project Settings → Cloud Messaging → Apple app configuration

---

## App-Flow

```
Start
  └─ Kein Account → Onboarding (Anime-Stil)
       ├─ Name eingeben
       └─ Haushalt erstellen (→ 6-stelliger Code) ODER beitreten

Hauptansicht
  ├─ Eingang: Anfragen die du beantworten sollst
  │    └─ Tippe eine an → Wähle:
  │         ✅ Mache ich
  │         🤔 Mache ich vielleicht
  │         ❌ Mache ich nicht
  │         → Claude (Haiku) generiert einzigartigen lustigen Spruch
  │         → Manga-Sprechblase erscheint mit Animation
  ├─ Gesendet: Deine Anfragen + Antworten
  └─ Haushalt: Partner-Code + Profil

Design: Moderner Anime-Stil
  - Dunkler Navy-Hintergrund mit Neon-Glows
  - Hot Pink + Electric Purple + Cyan Palette
  - Manga-Sprechblasen für die Sprüche
  - Funkelnd animierte Sterne im Hintergrund
  - Federnde Animationen
```

---

## Kosten (Firebase + Anthropic)
| Dienst | Kosten |
|---|---|
| Firebase Free Tier | 0 € (für 2 Personen mehr als ausreichend) |
| Firebase Functions (Blaze) | ~0 € bei wenigen täglichen Anfragen |
| Claude Haiku API | ~$0.0001 pro Spruch (praktisch kostenlos) |
