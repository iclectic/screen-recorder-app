# Nimiteim Mobile

The iOS and Android client. The product story, the mark, and the build plan
live in the [root README](../README.md) and the [plan](../plan.md).

> **Status:** On-device recorder. The app boots, authenticates when Supabase
> is configured, and records with the microphone after you tap start. You pick
> a note shape, keep the note on the device, and Home briefs you from it. Ask
> quotes a line from text you kept. The kept note is in a local SQLite
> database, and the audio file stays on disk. After you stop, transcription
> runs on the device. This build has no speech model yet, so the note says so
> and keeps the audio. The note shape then fills from lines that name its
> fields, and you can edit those fields before Keep. Upload and conferencing
> are still ahead.

---

## Product overview

Nimiteim turns conversations into structured, useful meeting intelligence.

The core mobile experience is intentionally simple:

```
Open Nimiteim → Pick a note shape → Tap Start → Talk → Stop → Keep on this device
```

Before the next conversation, Home shows open actions and recent decisions
from what you kept. Ask searches those notes and quotes the line. The audio
file is not uploaded.

For conferencing:

```
Open Nimiteim → Start Meeting → Invite people → Talk → End → Receive notes
```

The mobile app supports two primary recording modes:

- **In-person recording** — the device microphone (meetings, interviews, voice
  notes).
- **Nimiteim Conference** — audio conferencing powered by LiveKit, recorded
  server-side.

Nimiteim does **not** capture audio from third-party apps (Zoom, Meet, phone
calls, etc.) — mobile platforms restrict this and it is out of scope.

---

## Flutter / Dart version

Dart 3.11 or newer, as set in `pubspec.yaml`. Use a current Flutter stable.
Run `flutter --version` to confirm the toolchain.

---

## Architecture

A pragmatic feature-first architecture with clear separation between UI and
business logic. State management uses Riverpod; routing uses go_router.

```
mobile/lib/
├── main.dart
├── app/                # App shell, router, routes, theme
├── core/
│   ├── api/            # API exceptions
│   ├── config/         # Environment configuration
│   ├── intelligence/   # Note shapes, brief, Ask, captured meeting
│   ├── models/         # Domain models (Meeting, Recording, ...)
│   ├── services/       # Riverpod providers (Supabase client, auth, ...)
│   └── storage/        # Secure storage wrapper
├── features/
│   ├── auth/           # data / application / presentation
│   ├── home/           # presentation
│   ├── meetings/       # data / application / presentation
│   ├── memory/         # Notes kept on this device (SQLite)
│   ├── recorder/       # Microphone recorder
│   ├── conference/     # presentation (placeholder)
│   └── settings/       # presentation
└── shared/
    ├── widgets/        # Reusable widgets (logo, loading/empty/error views)
    └── formatting/     # Date/duration formatting helpers
```

A normal feature follows:

```
Page → Riverpod Controller/Notifier → Repository → Supabase / REST / Native Service
```

Example (recorder):

```
RecorderPage → RecorderController → AudioRecorderService → native recorder
```

Keeping a note adds a `CapturedMeeting` to `MeetingMemoryController`, which
writes it to the on-device SQLite database. The audio file is already on disk.

---

## Dependencies

| Package | Purpose |
| --- | --- |
| `flutter_riverpod` | State management (auth, meetings, recorder, etc.) |
| `go_router` | Routing, auth redirects, deep links |
| `supabase_flutter` | Auth, Postgres, storage, realtime |
| `flutter_secure_storage` | Locally persisted sensitive values (no passwords) |
| `flutter_dotenv` | Environment configuration |
| `permission_handler` | Microphone permission, requested when recording starts |
| `path_provider` | App-controlled directory for the audio file |
| `share_plus` | Native share sheet for invites (not wired yet) |
| `audio_session` | Audio session handling (interruptions are still ahead) |
| `record` | Microphone recording behind `AudioRecorderService` |
| `livekit_client` | Audio conferencing (not wired yet) |
| `intl` | Date/time formatting |
| `mocktail` | Test doubles |

---

## Supabase setup

1. Create a Supabase project at https://supabase.com.
2. Enable Email/Password auth.
3. Create the tables listed in the [Data model](#data-model) section below.
4. Enable Row Level Security on every table (see [Security rules](#security-rules)).
5. Create a `profiles` table populated by a trigger on `auth.users` (a typical
   pattern: insert a row into `profiles` with `id = new.id` and
   `display_name = new.raw_user_meta_data->>'display_name'`).

Only the **anon/public** key is used in the app. The **service-role key** must
never be placed in the Flutter client.

### Data model

The mobile app is built around these conceptual tables:

- `profiles` — `id`, `display_name`, `email`, `avatar_url`, `created_at`, `updated_at`
- `meetings` — `id`, `owner_id`, `title`, `type`, `status`, `started_at`, `ended_at`, `created_at`, `updated_at`
- `meeting_participants` — `id`, `meeting_id`, `user_id`, `display_name`, `livekit_identity`, `created_at`
- `recordings` — `id`, `meeting_id`, `storage_path`, `mime_type`, `duration_ms`, `source_type`, `status`, `created_at`, `uploaded_at`
- `transcript_segments` — `id`, `meeting_id`, `participant_id`, `speaker_label`, `start_ms`, `end_ms`, `text`, `created_at`
- `meeting_notes` — `id`, `meeting_id`, `summary`, `key_points`, `key_decisions`, `topics`, `created_at`, `updated_at`
- `action_items` — `id`, `meeting_id`, `assignee_id`, `assignee_name`, `description`, `due_at`, `status`, `created_at`, `updated_at`

A SQL migration is not included in Milestone 1; create the tables and RLS
policies in your Supabase project. The Flutter repositories speak to these
tables via the Supabase client.

---

## Environment variables

Copy `.env.example` to `.env` and fill in real values:

```sh
cp .env.example .env
```

```env
SUPABASE_URL=https://YOUR_PROJECT.supabase.co
SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
API_BASE_URL=https://api.nimiteim.com
LIVEKIT_URL=wss://YOUR_LIVEKIT_HOST
```

**Never** commit `.env` (it is git-ignored). **Never** put these in the app:

- `SUPABASE_SERVICE_ROLE_KEY`
- `LIVEKIT_API_SECRET`
- `TRANSCRIPTION_API_KEY`
- `LLM_API_KEY`

Those belong server-side only.

If `.env` is missing or Supabase is not configured, the app still boots and
surfaces a clear configuration notice on the login and settings screens.

---

## Android setup

- App label: `Nimiteim` (`android/app/src/main/AndroidManifest.xml`)
- Application ID: `com.nimiteim.app` (`android/app/build.gradle.kts`)
- MainActivity package: `com.nimiteim.app`

`RECORD_AUDIO` is declared. The system asks for it when a recording starts,
not at launch. No unrelated permissions are requested.

To change the application ID before release, update `namespace` and
`applicationId` in `android/app/build.gradle.kts` and move
`MainActivity.kt` to the matching package path.

Run on Android:

```sh
flutter run -d <android-device-id>
```

---

## iOS setup

- Display name: `Nimiteim` (`ios/Runner/Info.plist` → `CFBundleDisplayName`)
- Bundle identifier: `com.nimiteim.app` (`ios/Runner.xcodeproj/project.pbxproj`)

`NSMicrophoneUsageDescription` is set. The system asks when a recording
starts. Open `ios/Runner.xcworkspace` in Xcode to set the signing
team and any required capabilities.

To change the bundle identifier before release, update
`PRODUCT_BUNDLE_IDENTIFIER` in `ios/Runner.xcodeproj/project.pbxproj`.

Run on iOS:

```sh
flutter run -d <ios-device-id>
```

---

## How to run

```sh
cd mobile
flutter pub get
cp .env.example .env   # then edit .env with real values
flutter run
```

---

## How to test

```sh
cd mobile
dart format lib test
flutter analyze
flutter test
```

Tests cover: model serialization, enum parsing, meeting status transitions,
auth controller state, meetings controller state, and widget rendering for
login, signup, home, meetings, and meeting detail screens. External
dependencies are mocked/faked — no real Supabase credentials are required.

---

## Current milestones

- [x] **On-device recorder:** microphone permission, visible Recording
      indicator, pause/resume/stop, note templates, keep-on-device notes,
      pre-meeting brief, and Ask over kept text.
- [x] **Milestone 1 — Foundation:** Flutter project, Nimiteim branding,
      Material 3 light/dark theme, Riverpod, go_router, Supabase setup, env
      config, auth (login/signup/session restore), auth-aware routing, home,
      bottom nav, meeting models, repository abstractions, meetings list,
      meeting detail shell, settings, recorder/conference route placeholders,
      tests.
- [x] **Milestone 2 — Recorder:** microphone permission, recorder
      service/controller, local recording, timer, pause/resume/stop,
      recording UI, file stays in app storage until you keep or discard it.
      Audio session interruptions are still ahead.
- [ ] **Milestone 3 — Upload + Processing:** meeting creation, signed upload,
      retry, processing state, history integration.
- [ ] **Milestone 4 — AI Meeting Results:** transcript, speaker labels/rename,
      summary, key points/decisions, action items.
- [ ] **Milestone 5 — Conference:** LiveKit audio rooms, mute, participants,
      active speaker, leave/end.
- [ ] **Milestone 6 — Conference Recording + Invites:** invite links, share
      sheet, deep links, server-side recording.
- [ ] **Milestone 7 — Meeting Q&A:** Ask already quotes kept text on device.
      Still ahead: timestamps, a store that survives restart, and any answer
      that is more than the quote.
- [ ] **Milestone 8 — Polish:** push notifications, offline, accessibility,
      loading states, release config.

---

## Known limitations

- Conferencing is still a route placeholder.
- Automatic transcription runs on the device after you stop. This build has
  no speech model, so the saved note says the device cannot transcribe on its
  own yet and the audio file stays. The note shape fills on the device when
  a transcript line names a field. Ask searches summary, decisions, points,
  actions, and transcript lines, including a line you edited. A hit names
  the meeting and opens that line.
- Notes kept from the phone recorder live in SQLite, and the audio file stays
  on disk. Cloud meeting history is still the Supabase list, and those records
  show placeholder notes until processing is connected.
- Calendar stays off until Use Google Calendar is tapped. This build has no
  Google sign-in client, so that request is declined and Home stays as it is.
  A granted calendar names the next event. The reminder shows on Home at the
  lead time. It is not a system notification while the app is closed.
- No push notifications yet.
- No realtime meeting status updates yet (refresh via pull-to-refresh).
- Supabase SQL migrations/RLS policies are documented but not shipped as files.

---

## Conferencing architecture (planned)

```
Nimiteim iOS/Android users
        ↓
LiveKit Room (audio only)
        ↓
Server-side Egress/Recording
        ↓
Cloud Storage → Transcription → Nimiteim Notes
```

Individual participant tracks are preferred so each speaker maps cleanly to
transcript segments. LiveKit access tokens are short-lived and generated
server-side; the LiveKit API secret never enters the Flutter app.

---

## Recording architecture

```
RecorderPage → RecorderController → AudioRecorderService → native recorder
```

The path above is what the phone uses now. Upload is not wired to it.

- Recordings are stored in an app-controlled directory. A kept note points at
  that file for the session. Upload, when it exists, stays a separate choice.
- Planned upload: a replaceable repository, a signed URL, object storage,
  then a backend confirmation. A failed upload keeps the local file and
  offers retry. Processing, when it is server-side, is something the app
  polls. None of that runs on the keep path today.

---

## Security rules

1. Never commit API secrets.
2. Never put the Supabase service-role key in Flutter.
3. Never put the LiveKit API secret in Flutter.
4. Never put transcription/LLM provider secrets in Flutter.
5. Use short-lived LiveKit access tokens (generated server-side).
6. Use authenticated storage.
7. Enable Supabase RLS on all tables.
8. Restrict meeting/recording/transcript/notes access per owner/participant.
9. Use HTTPS.
10. Do not log passwords or access tokens.
11. Store sensitive local tokens in `flutter_secure_storage`.
12. Clearly disclose active recording; no covert recording features.

---

## Roadmap

The order of work, and the exit criteria for each phase, are in the
[plan](../plan.md). The milestones above are the earlier breakdown.
Where they disagree with the plan, the plan wins: local memory that survives
a restart comes before upload, and a transcript is on-device before any
model call.

---

© 2026 Nimiteim
