# Nutrivoya

Nutrivoya is an AI-powered meeting recorder, audio conferencing, transcription,
and meeting intelligence application.

This repository contains two Nutrivoya clients that share the same backend,
account system, meetings, recordings, transcripts, AI-generated notes, and
action items:

- **Nutrivoya Desktop** — the existing Electron + React screen-recording
  application (`src/`, `backend/`). It provides desktop screen capture, desktop
  microphone/system audio, and desktop meeting recording.
- **Nutrivoya Mobile** — a Flutter app for iOS and Android (`mobile/`). It
  provides in-person microphone recording, voice notes, audio conferencing,
  meeting history, transcripts, summaries, and action items.

> The repository name (`screen-recorder-app`) is retained for now; the
> user-facing product name is **Nutrivoya** everywhere.

## Repository layout

```
screen-recorder-app/
├── src/            # Nutrivoya Desktop (Electron + React)
├── backend/        # Node/Express upload backend (prototype)
├── docs/           # Existing desktop API & user-flow docs
├── mobile/         # Nutrivoya Mobile (Flutter) — see mobile/README.md
└── README.md
```

## Nutrivoya Desktop (Electron)

A secure, user-friendly screen recording desktop application built with Electron and React.

## Features
- **User Consent & Permissions**: Prompts for user consent and audio permissions before recording.
- **Chunked Uploads**: Uploads recordings in 5MB chunks with resumable and retry logic.
- **Event Reminders**: Notifies users of upcoming events/meetings.
- **Secure Token Storage**: Uses OS keychain (via `keytar`) to store tokens and sensitive data.
- **Clear Recording Indicators**: Shows a blinking dot and status when recording is active.
- **Robust Error Handling**: User-friendly error dialogs and guidance.
- **Temporary Data Management**: Recordings are stored only in memory and purged after upload or cancellation.

## Setup
1. **Install dependencies**:
   ```sh
   npm install
   ```
2. **Run the app**:
   ```sh
   npm start
   ```
3. **Build for production**:
   ```sh
   npm run build
   ```

## Development
- Electron main process: `src/main.ts`
- Renderer (React): `src/renderer/components/`
- Secure storage: `src/secureStore.ts`
- Mock APIs: `src/renderer/api/`

## Documentation
- [API Reference](docs/api.md)
- [User Flows](docs/user-flows.md)
- [Nutrivoya Mobile](mobile/README.md)

## Nutrivoya Mobile (Flutter)

The Flutter mobile client lives in `mobile/`. It is at Milestone 1
(Foundation): authentication, navigation, meeting models, and the meeting shell
are in place; recording and conferencing arrive in later milestones.

Quick start:

```sh
cd mobile
flutter pub get
cp .env.example .env   # edit with your Supabase keys
flutter run
```

See [mobile/README.md](mobile/README.md) for full setup, architecture, and
roadmap.

## Security Notes
- All API calls use HTTPS in production.
- Tokens and sensitive data are never stored in plain text.
- Service-role keys, LiveKit API secrets, and provider secrets are never placed
  in the Flutter client — they belong server-side only.

---

© 2026 Nutrivoya
