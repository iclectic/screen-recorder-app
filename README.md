# Nimiteim

Nimiteim Technologies. Beyond listening. Into understanding.

Nimiteim is a meeting recorder that stays out of the call.

It is the product name everywhere in this repository. The git repository is
still `screen-recorder-app`.

Two clients share one idea: capture the conversation on a device you already
have, with no guest bot in the meeting.

- **Nimiteim Desktop** (`src/`, `backend/`) records a window and its audio on
  this computer, so a Zoom, Meet, or Teams call can be captured without anyone
  else joining.
- **Nimiteim Mobile** (`mobile/`) records an in-person conversation on the
  phone microphone. You pick the note shape first. The audio file and the
  notes stay on the device. Home shows open actions and recent decisions
  before the next conversation, and Ask quotes the line they came from.

Ask searches text you kept. It does not call a model, and it does not upload
the recording. Automatic transcription and upload are still later milestones.

## Repository layout

```
screen-recorder-app/
├── src/            # Nimiteim Desktop (Electron + React)
├── backend/        # Node/Express upload backend (prototype)
├── docs/           # Existing desktop API & user-flow docs
├── mobile/         # Nimiteim Mobile (Flutter) — see mobile/README.md
└── README.md
```

## Nimiteim Desktop (Electron)

Records the meeting on this computer. No bot joins the call. The window title
is Nimiteim.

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
- [Nimiteim Mobile](mobile/README.md)

## Nimiteim Mobile (Flutter)

The Flutter client lives in `mobile/`. You can record on the phone, keep
structured notes on the device, walk in with a brief from those notes, and
ask what was said. Conferencing and automatic transcription are still ahead.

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

© 2026 Nimiteim Technologies
