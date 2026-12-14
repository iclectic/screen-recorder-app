<p align="center">
  <img src="docs/brand/wordmark.svg" alt="nimiteim" width="480" />
</p>

<p align="center">
  <strong>The meeting stays yours.</strong><br />
  Record it on a device you already hold. No bot joins the call.
</p>

<p align="center">
  <a href="plan.md">Plan</a>
  &nbsp;·&nbsp;
  <a href="mobile/README.md">Mobile</a>
  &nbsp;·&nbsp;
  <a href="docs/user-flows.md">Desktop flows</a>
  &nbsp;·&nbsp;
  <a href="docs/api.md">Desktop API</a>
</p>

Nimiteim is a meeting recorder for people who want the notes and refuse the guest in the room. You tap, a **Recording** indicator stays on screen, and the audio stays on that device. Before the next conversation, Home shows open actions and recent decisions from what you kept. Ask quotes the line it found.

The public shape of [MeetJamie](https://www.meetjamie.ai/) is the category: capture the meeting you are already in, then turn it into a brief, a note, and an answer you can check. Nimiteim is built toward that loop, with a harder default. Nothing is uploaded to draft a summary, and nothing is invented when the text is not there.

The git repository is still named `screen-recorder-app`. The product name, in the app and in these docs, is Nimiteim.

---

## What you can do today

<table>
  <tr>
    <td width="52"><img src="docs/brand/mark.svg" alt="" width="40" /></td>
    <td>
      <strong>On the phone.</strong> Pick a note shape, tap start, talk, stop, and keep the note on the device. Home briefs you from those notes. Ask searches them and quotes the matching line.
    </td>
  </tr>
  <tr>
    <td></td>
    <td>
      <strong>On the computer.</strong> The Electron app records a window you select, writes the file on that computer, and lets you keep the note and ask it. Nothing joins the call.
    </td>
  </tr>
</table>

The phone keeps the note in SQLite. The computer keeps its own note beside the recording file. Sync is off until you turn it on and set a passphrase. The note is locked on the device first, and the locked copy has no readable title or transcript. Sending that copy needs the Supabase project from [step 18](plan.md). Recording works with nobody signed in.

| | Today |
| --- | --- |
| Microphone starts only after you tap | Yes |
| **Recording** is a word on screen, not only a colour | Yes |
| Pause, resume, stop | Yes |
| Note shapes: general, standup, client call, interview, 1:1, decisions | Yes |
| Audio file stays in app storage | Yes |
| Brief of open actions and recent decisions | Yes. Each line names the meeting it came from. Completed actions stay off the brief |
| Ask across those notes, with a quote | Yes. It searches text, cites the meeting, and opens that line. It does not call a model |
| Notes still there after you force-quit | Yes. The note is in a local database, and the audio file stays with it |
| Automatic transcript | On the device, after you stop. This build has no speech model, so the note says so and keeps the audio. When a model is present, the lines are labeled Speaker and you can edit them |
| Note shape fills in | On the device, from lines that name the shape's fields. You can edit every field before Keep. A network draft is a separate button, and this build sends nothing |
| Calendar | Off until you turn it on from the brief. Google Calendar is the reader. This build has no Google sign-in client, so the request is declined and Home stays as it is. A granted calendar names the next event |
| A bot in the call | No, and that stays no |

---

## How a conversation moves through Nimiteim

```mermaid
flowchart LR
  shape["Pick a note shape"] --> consent["Tap start"]
  consent --> live["Recording stays visible"]
  live --> review["Review the note"]
  review --> keep["Keep on this device"]
  keep --> home["Brief on Home"]
  home --> ask["Ask, with a quote"]
```

1. **Before you talk**, you choose the shape of the note. A standup asks what moved and what is blocked. A client call asks what you promised. The review screen matches that choice.
2. **While you talk**, the microphone is live only because you tapped, and the screen says Recording.
3. **When you stop**, you write the summary, the decisions, and the actions. You can keep them or discard the take.
4. **Before the next one**, Home lists open actions and recent decisions from what you kept.
5. **When you forget a line**, Ask searches the summary, the decisions, the actions, and any transcript text you stored with the note, and it shows the line.

Ask is lexical search with stop-words removed. If nothing matches, it says so. It does not paraphrase, and it does not send the recording anywhere.

---

## The mark

<p align="center">
  <img src="docs/brand/mark.svg" alt="Nimiteim mark" width="96" />
</p>

Five mint bars, the lowercase name, and a mint dot, on a dark plate. That is the whole identity.

| Token | Value | Where it shows |
| --- | --- | --- |
| Mark | `#2EE6C0` | Waveform and dot |
| Plate | `#161C24` | The lockup behind the name |
| Seed | `#14C4A8` | Material 3 light and dark themes |
| Recording | `#DC2626` | The live indicator, always next to the word Recording |

Source files: [`docs/brand/wordmark.svg`](docs/brand/wordmark.svg) and [`docs/brand/mark.svg`](docs/brand/mark.svg). The same geometry is drawn in the Flutter app by `NimiteimLogo` and `NimiteimWordmark`.

---

## Repository

```
screen-recorder-app/
├── plan.md             # The build we follow, one step at a time
├── docs/
│   ├── brand/          # Wordmark and mark
│   ├── plan.md         # Design notes behind the build
│   ├── api.md          # Desktop API notes
│   └── user-flows.md   # Desktop capture flows
├── mobile/             # Nimiteim on iOS and Android (Flutter)
├── src/                # Nimiteim Desktop (Electron + React)
├── backend/            # Upload prototype for the desktop client
└── README.md
```

| Client | Stack | Role today |
| --- | --- | --- |
| Mobile | Flutter, Riverpod, go_router | Recorder, on-device notes, brief, Ask |
| Desktop | Electron, React, TypeScript | Window and audio capture, with consent |
| Backend | Node, Express | Chunked upload prototype for desktop recordings |

Accounts on mobile use Supabase when you configure it. Service-role keys, LiveKit secrets, and model keys do not belong in either client.

---

## Run the phone app

Requires Flutter on the stable channel and Dart 3.11 or newer (`mobile/pubspec.yaml`).

```sh
cd mobile
flutter pub get
cp .env.example .env   # anon key only; the app boots without it
flutter run
```

```sh
cd mobile
dart format lib test
flutter analyze
flutter test
```

Microphone permission is declared on Android (`RECORD_AUDIO`) and iOS (`NSMicrophoneUsageDescription`). The system prompt appears when you start a recording, not at launch.

Setup, the Supabase tables, and the security rules are in [mobile/README.md](mobile/README.md).

## Run the desktop app

```sh
npm install
npm start
```

`npm run build` produces the production bundle. `npm run test:desktop` checks that a kept recording can be asked and the answer is a quote. The main process is `src/main.ts`. The React UI is `src/renderer/`. A recording is written under the app data folder before anything else happens. This build has no speech model, so the review screen says so and keeps the file. Tokens go through the OS keychain (`keytar`), not a text file.

---

## Principles

These are the rules a change has to keep. The [plan](plan.md) turns them into steps with a test for each one.

1. **Nimiteim never joins the meeting.** Capture happens on a device the person is already using.
2. **Recording is obvious.** A label, a timer, and a colour. Never colour alone.
3. **The microphone waits for a tap.** Permission is requested at the start of a recording.
4. **The audio's default home is the device.** Upload is a later, separate choice.
5. **Ask shows its source.** A quote, or an honest miss. No invented paragraph.
6. **Secrets stay on the server.** The anon key is the only Supabase key a client may hold.
7. **A person can edit the note.** A draft, when one exists, is a suggestion sitting in fields the user owns.
8. **One obvious next action** on each screen.

---

## The plan, in short

The steps we follow are in [plan.md](plan.md). This is the order of work.

| Phase | Outcome |
| --- | --- |
| 1. Memory that survives | A kept note is still there after the app is killed. The audio file and the note agree. |
| 2. Capture you can trust | Interruptions, backgrounding, a full disk, and a revoked permission have a defined result. |
| 3. Words on the device | A transcript is produced without a network call. The user can edit it. Failure keeps the audio and the typed note. |
| 4. Notes worth sending | Each note shape fills the fields it promises. Anything that would leave the device waits for an explicit tap. |
| 5. Ask and the brief, with sources | Answers cite a meeting and a time. The brief is built from notes that survived a restart, and it is quiet when there is nothing to say. |
| 6. Desktop, same standard | A window capture becomes the same kind of note as a phone recording. Still no guest in the call. |
| 7. The hour before | With calendar permission, Home names the next meeting. Without it, Home works as it does now. |
| 8. The release bar | Accessibility, performance budgets, and logs that never contain audio or transcript text. |

Conferencing, team sharing, and account sync come after this, and only as a choice. They are not the pipe the recorder depends on.

---

## Engineering bar

A screen is finished when a new person can tell what it is for, what to tap, and what happens if it fails.

- **State lives in controllers**, behind repositories. Widgets render. The recorder's phases are tested without a microphone.
- **Every primary screen** has a loading state, an empty state, and an error that names the next action.
- **Touch targets** stay at least 48 pixels. Type comes from the Material 3 theme, not one-off sizes scattered through pages.
- **Recording UI** keeps the word Recording next to the red accent `#DC2626`.
- **Tests** cover the note shapes, the brief, Ask (including no match), the recorder state machine, and the auth and meeting screens. `flutter test` from `mobile/` is the check.
- **Logs** may contain durations, error codes, and state names. They do not contain audio, transcripts, or note text.
- **Dependencies** that can see the microphone, the file system, or the network sit behind an interface with a fake in tests.

The plan's release section is the list a build has to pass before it is called done.

---

## Security

- Production API calls use HTTPS.
- Tokens sit in the platform keychain (`flutter_secure_storage` on mobile, `keytar` on desktop).
- Do not put a service-role key, a LiveKit secret, or a model key in either client.
- Do not log passwords, access tokens, audio, or transcript text.
- Recording is disclosed on screen. There is no silent-capture feature to add.

---

## Status

Nimiteim records, keeps the note in a local database, briefs you from it, and answers from the lines you kept. Ask cites the meeting and, for a transcript line, the time, and opens that line. The desktop app keeps the same kind of note for a window you select. Home can name the next calendar event after you turn that on, and it stays the same Home when the calendar is off. This build has no speech model and no Google sign-in client, and it does not send a transcript anywhere. The desktop can ask before it records a meeting app, and a quiet stretch stops into review. Automatic start is off until you turn it on. This build does not yet see which app holds the microphone. You can rename a speaker, and that name stays with the local speaker id. Play uses the recording already on the device. A meeting can draft a follow-up you edit and copy. Nimiteim does not send it. In the day before a calendar meeting with attendees, Home can offer a consent note. That switch is off until you turn it on, and this build does not send the mail. The phone icon is the Nimiteim mark. A quote can seek the recording on the device. Record, keep, transcribe, brief, and Ask do not call the network. A meeting can be exported as Markdown, without the audio path. A workflow can show what it would do, and nothing is sent until Run. No tool is connected, so Run sends nothing. Sync is off until you turn it on. Turning it on says the server can read the note, because this build cannot encrypt it. Cold start on a phone, and a measured two-hour recording, are still open. The order and the exit test for each step are in [plan.md](plan.md).
