# Nutrivoya Mobile

Nutrivoya is an AI-powered meeting recorder, audio conferencing, transcription,
and meeting intelligence application. This package contains the **Nutrivoya
mobile client**, built with Flutter for iOS and Android.

Nutrivoya mobile will eventually share the same backend, account system,
meetings, recordings, transcripts, AI-generated notes, and action items as the
Nutrivoya desktop client (the existing Electron app in this repository).

> **Status:** Milestone 1 — Foundation. The app boots, authenticates, navigates,
> and renders the meeting shell. Recording, conferencing, and AI processing are
> wired as routes/placeholders and arrive in later milestones.

---

## Product overview

Nutrivoya turns conversations into structured, useful meeting intelligence.

The core mobile experience is intentionally simple:

```
Open Nutrivoya → Tap Record → Talk → Tap Finish → Receive transcript + notes
```

For conferencing:

```
Open Nutrivoya → Start Meeting → Invite people → Talk → End → Receive notes
```

The mobile app supports two primary recording modes:

- **In-person recording** — the device microphone (meetings, interviews, voice
  notes).
- **Nutrivoya Conference** — audio conferencing powered by LiveKit, recorded
  server-side.

Nutrivoya does **not** capture audio from third-party apps (Zoom, Meet, phone
calls, etc.) — mobile platforms restrict this and it is out of scope.

---

## Flutter / Dart version

- Flutter 3.41.1 (channel stable)
- Dart 3.11.0

Run `flutter --version` to confirm your toolchain matches.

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
│   ├── models/         # Domain models (Meeting, Recording, ...)
│   ├── services/       # Riverpod providers (Supabase client, auth, ...)
│   └── storage/        # Secure storage wrapper
├── features/
│   ├── auth/           # data / application / presentation
│   ├── home/           # presentation
│   ├── meetings/       # data / application / presentation
│   ├── recorder/       # presentation (placeholder for M2)
│   ├── conference/     # presentation (placeholder for M5)
│   ├── transcript/     # (reserved)
│   ├── notes/          # (reserved)
│   ├── assistant/      # (reserved)
│   └── settings/       # presentation
└── shared/
    ├── widgets/        # Reusable widgets (logo, loading/empty/error views)
    └── formatting/     # Date/duration formatting helpers
```

A normal feature follows:

```
Page → Riverpod Controller/Notifier → Repository → Supabase / REST / Native Service
```

Example (recorder, future milestone):

```
RecorderPage → RecorderController → RecorderRepository → AudioRecorderService → native recorder
```

---

## Dependencies

| Package | Purpose |
| --- | --- |
| `flutter_riverpod` | State management (auth, meetings, recorder, etc.) |
| `go_router` | Routing, auth redirects, deep links |
| `supabase_flutter` | Auth, Postgres, storage, realtime |
| `flutter_secure_storage` | Locally persisted sensitive values (no passwords) |
| `flutter_dotenv` | Environment configuration |
| `permission_handler` | Lazy permission requests (used in later milestones) |
| `path_provider` | App-controlled file paths (used in later milestones) |
| `share_plus` | Native share sheet for invites (used in later milestones) |
| `audio_session` | Audio session/interruption handling (later milestones) |
| `record` | Microphone recording behind a service (later milestones) |
| `livekit_client` | Audio conferencing (later milestones) |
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
API_BASE_URL=https://api.nutrivoya.com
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

- App label: `Nutrivoya` (`android/app/src/main/AndroidManifest.xml`)
- Application ID: `com.nutrivoya.app` (`android/app/build.gradle.kts`)
- MainActivity package: `com.nutrivoya.app`

Microphone permission will be added in Milestone 2 (requested lazily, only when
recording begins). No unrelated permissions are requested.

To change the application ID before release, update `namespace` and
`applicationId` in `android/app/build.gradle.kts` and move
`MainActivity.kt` to the matching package path.

Run on Android:

```sh
flutter run -d <android-device-id>
```

---

## iOS setup

- Display name: `Nutrivoya` (`ios/Runner/Info.plist` → `CFBundleDisplayName`)
- Bundle identifier: `com.nutrivoya.app` (`ios/Runner.xcodeproj/project.pbxproj`)

A microphone usage description (`NSMicrophoneUsageUsageDescription`) will be
added in Milestone 2. Open `ios/Runner.xcworkspace` in Xcode to set the signing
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

- [x] **Milestone 1 — Foundation:** Flutter project, Nutrivoya branding,
      Material 3 light/dark theme, Riverpod, go_router, Supabase setup, env
      config, auth (login/signup/session restore), auth-aware routing, home,
      bottom nav, meeting models, repository abstractions, meetings list,
      meeting detail shell, settings, recorder/conference route placeholders,
      tests.
- [ ] **Milestone 2 — Recorder:** microphone permission, audio session,
      recorder service/controller, local recording, timer, pause/resume/stop,
      recording UI, safe file persistence.
- [ ] **Milestone 3 — Upload + Processing:** meeting creation, signed upload,
      retry, processing state, history integration.
- [ ] **Milestone 4 — AI Meeting Results:** transcript, speaker labels/rename,
      summary, key points/decisions, action items.
- [ ] **Milestone 5 — Conference:** LiveKit audio rooms, mute, participants,
      active speaker, leave/end.
- [ ] **Milestone 6 — Conference Recording + Invites:** invite links, share
      sheet, deep links, server-side recording.
- [ ] **Milestone 7 — Meeting Q&A:** ask-a-meeting with transcript references.
- [ ] **Milestone 8 — Polish:** push notifications, offline, accessibility,
      loading states, release config.

---

## Known limitations (Milestone 1)

- Recording and conferencing are route placeholders only.
- Meeting transcript/notes/actions tabs show placeholder content until the
  processing pipeline is connected.
- No push notifications yet.
- No realtime meeting status updates yet (refresh via pull-to-refresh).
- Supabase SQL migrations/RLS policies are documented but not shipped as files.

---

## Conferencing architecture (planned)

```
Nutrivoya iOS/Android users
        ↓
LiveKit Room (audio only)
        ↓
Server-side Egress/Recording
        ↓
Cloud Storage → Transcription → Nutrivoya Notes
```

Individual participant tracks are preferred so each speaker maps cleanly to
transcript segments. LiveKit access tokens are short-lived and generated
server-side; the LiveKit API secret never enters the Flutter app.

---

## Recording architecture (planned)

```
RecorderPage → RecorderController → RecorderRepository → AudioRecorderService → native recorder
```

- Recordings are stored in an app-controlled directory until upload succeeds.
- Upload uses a replaceable `RecordingUploadRepository` (signed URL → object
  storage → backend confirmation).
- Failed uploads preserve the local file and offer retry.
- Processing runs server-side; the app polls/refreshes status.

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

See [Current milestones](#current-milestones). The long-term vision unifies
mobile and desktop clients against a shared backend so every recording source
(in-person, voice memo, conference, desktop capture) flows through one
pipeline: recording → transcript → summary → key decisions → action items →
search → Q&A.

---

© 2026 Nutrivoya
