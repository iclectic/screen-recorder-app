<p align="center">
  <img src="brand/mark.svg" alt="Nimiteim mark" width="72" />
</p>

# Nimiteim plan

The build order we follow is [plan.md](../plan.md), at the repository root. This file is the design behind those steps: the threat model, the system shape, and the release checklist. If the two disagree about what to build next, follow `plan.md` and fix this file.

How Nimiteim reaches the meeting-memory loop people already recognise from [MeetJamie](https://www.meetjamie.ai/), at a bar a staff engineer would sign: private by default, obvious when it is listening, and precise about what it knows.

This is a build plan, not a calendar. Each phase has an outcome and a definition of done. A phase is finished when that definition is true in the product and covered by tests, not when the code exists somewhere on a branch.

The product name is Nimiteim. The repository is still `screen-recorder-app`.

---

## The bar

MeetJamie's public product is a desktop recorder that does not sit in the participant list. It captures the meeting you are already in, writes a transcript and a note, lets you ask across past meetings, and prepares you for the next one. People adopt it because the bot is the part they hate: a guest in a client call, a name in a board meeting, a recording policy they did not choose.

Nimiteim is that category, with a stricter default and a calmer surface.

| MeetJamie's loop | Nimiteim |
| --- | --- |
| Capture without joining the call | Same rule. Phone microphone for the room. Desktop window and audio for the screen. No participant named Nimiteim. |
| Transcript, summary, actions | The note shapes exist today and are filled by the person. Automatic transcript and drafted fields come later, on device first. |
| Ask your meetings | Ask exists today as search that quotes the line. It grows timestamps and a real index. It does not grow a habit of inventing. |
| A brief before you walk in | Home already lists open actions and recent decisions from notes kept this session. It has to survive a restart, then attach to a calendar event. |
| Works across Meet, Zoom, Teams, and in person | In person is the phone. The other three are the desktop capture, brought up to the same note. |
| Your data, handled carefully | The default is stronger: the audio and the note stay on the device until a person explicitly sends them somewhere. |

"Looks like a Google or Meta app" is not a visual costume. It is a set of properties those organisations are expected to hit, and that smaller teams can hit if they refuse to skip them:

- A person opens the app and knows the one thing to do.
- The listening state cannot be missed, including by someone who does not see colour.
- Failure has a sentence and a next step.
- The same gesture does the same thing on every screen.
- Performance is a budget, measured, not a hope.
- Privacy is a boundary in the architecture, not a paragraph in settings.
- What shipped is what the tests say shipped.

---

## What is true today

Honest inventory, so the plan starts from the code.

**Phone (`mobile/`)**

- Flutter app, Material 3 light and dark from seed `#14C4A8`, wordmark drawn in-app to match `docs/brand/`.
- Auth against Supabase when configured. The app boots and explains itself when it is not.
- Recorder: consent by tapping start, system microphone permission, pause, resume, stop, a visible Recording state, a timer.
- Six note shapes, chosen before recording: general, standup, client call, interview, 1:1, decisions. Each one changes the hint on the review screen.
- Keeping a note writes an audio file under app storage and a `CapturedMeeting` into SQLite on the device.
- Home builds a brief from open action items and recent decisions in that list.
- Ask searches summary, decisions, actions, and transcript lines with stop-words removed, and returns the quote. No model call. No upload.
- Meetings, notes, transcripts, and action items also exist as Supabase-shaped models. Cloud meeting detail still shows placeholders until processing exists.
- Conference is a route, not a room.

**Desktop (`src/`)**

- Electron window titled Nimiteim.
- The person picks a window. Capture uses that window. No participant is added.
- States: idle, recording, paused, review, kept, discarded, failed. Recording is a word on screen.
- The audio file is written on the computer first. Keep, reopen, and Ask use that file and its note.
- This build has no speech model. The review screen says so and keeps the file. Nothing is uploaded as part of keeping the note.

**What changed with the first two steps**

A kept note is stored in SQLite on the phone, and deleting the row deletes the audio file. The recorder opens the file when the take starts. An interruption, a full disk, a revoked permission, or leaving the screen stops or pauses into a state the person can see, and the partial file can still be kept. After stop, transcription runs on the device. This build has no speech model, so the note says so and keeps the audio. The note shape then fills from lines that name its fields, and Keep stores the text you left in those fields. Ask cites the meeting and the time, and opens that line. The desktop keeps the same kind of note for a window you select, and Ask on that computer returns a quote. Home names the next calendar event after you turn the calendar on from the brief, and a denied calendar leaves Home able to record. The desktop asks before it records a meeting app, and a quiet stretch stops into review. Automatic start is off until you turn it on. This build does not yet see which app holds the microphone. You can rename a speaker, and that name stays with the local speaker id. Play uses the recording already on the device. A meeting can draft a follow-up you edit and copy. Nimiteim does not send it. In the day before a calendar meeting with attendees, Home can offer a consent note. That switch is off until you turn it on, and this build does not send the mail. The phone icon is the Nimiteim mark. A quote can seek the recording on the device. Record, keep, transcribe, brief, and Ask do not call the network. A meeting can be exported as Markdown, without the audio path. A workflow can show what it would do, and nothing is sent until Run. No tool is connected, so Run sends nothing. Sync is off until you turn it on. Turning it on says the server can read the note, because this build cannot encrypt it. Cold start on a phone, and a measured two-hour recording, are still open.

---

## Principles

A change that breaks one of these is not a shortcut. It is a different product.

1. Nimiteim never joins the meeting as a participant.
2. Recording is labeled. Colour is an extra, never the only signal.
3. The microphone starts on a tap, and the permission prompt belongs to that tap.
4. The audio file's default home is the device that recorded it.
5. Ask either quotes a source or says it found nothing.
6. Service-role keys, LiveKit secrets, and model keys never ship in a client.
7. Every generated field is editable, and the screen says so.
8. Each screen has one primary action.
9. Logs may contain state names, durations, and error codes. They do not contain audio, transcripts, note text, or tokens.
10. There is no feature whose purpose is to record without the other people in the room being able to tell.

---

## The day it has to survive

A Tuesday, once the plan is real. This is the acceptance story the phases add up to.

**8:40.** You open Nimiteim. Home names the 9:00 client call. Under it: two open actions from last month's call with the same account, and the decision you kept about pricing. You did not paste anything this morning.

**8:58.** You tap Record on that event. The note shape is already Client call. The screen says Recording, shows the timer, and offers pause and stop. The other people can see your phone is in the meeting, and the app is not pretending otherwise.

**9:41.** You stop. A transcript is on screen, with the lines you want to fix already editable. You tap Draft note. The summary, the promise you made, and the follow-up date land in the client-call fields. You change one sentence. You tap Keep. The audio and the note are on the phone. Nothing has been uploaded.

**Wednesday.** You type "what did we promise about onboarding?" Ask returns the sentence from Tuesday and the time it was said. You open it. The note is still the one you edited.

**A laptop day.** The same account's weekly is on Meet. Nimiteim Desktop records the window. No new name appears in the participant list. When it stops, the note has the same shape as the phone note, and Ask on the phone can find it only if you have chosen to sync. Until you do, each device answers from what it holds.

That last sentence is deliberate. Sync is not required for the product to be true.

---

## Information architecture

Four places. More than four and the app starts explaining itself.

| Place | Job | Primary action |
| --- | --- | --- |
| Home | The next conversation, the brief, Ask, recent notes | Record |
| Recorder | Shape, live capture, review, keep or discard | Start, then Stop, then Keep |
| Meeting | Summary, transcript, actions, Ask about this one | Edit, or Ask |
| Settings | Account, privacy explanation, permissions, export | Open the privacy note |

Empty Home, with no kept notes, is a single sentence and a Record button. It does not show a fake brief.

Search is Ask. There is not a second search box with different rules.

---

## System shape

```mermaid
flowchart TD
  mic["Microphone or desktop capture"] --> file["Audio file on device"]
  file --> speech["On-device transcription"]
  speech --> draft["Draft fields for the note shape"]
  draft --> person["Person edits"]
  person --> store["Local meeting store"]
  store --> brief["Brief"]
  store --> ask["Ask, with a quote"]
  store --> export["Export or sync, only after a tap"]
```

**Capture.** One recorder state machine on the phone: idle, consent, recording, paused, review, saving, saved, discarded, failed. Desktop grows the same states. Transitions are the API. Widgets do not invent their own.

**File.** The audio is written to an app-controlled directory as it records, not held only in memory until stop. A crash mid-meeting leaves a playable file and a recoverable row.

**Store.** One local table of meetings the device has kept: id, title, shape, started at, duration, audio path, transcript segments, summary, decisions, actions, source (`phone` or `desktop`). This replaces the in-memory `MeetingMemoryController` list. Supabase remains the account system, not the system of record for a note you have not chosen to sync.

**Speech.** A replaceable `Transcriber` interface. The first implementation runs on device. Input is the audio file. Output is segments with start and end times, or a typed error. Tests use a fake that returns a fixture or a failure.

**Draft.** A replaceable `NoteDrafter` keyed by note shape. Input is the transcript and the shape. Output is the fields that shape promised, marked as a draft. If the implementation needs a network model, the button that calls it is explicit, and the row records that the text left the device. The default people should feel is local.

**Ask.** Retrieval over the local store. A hit carries meeting id, title, source field, quote, and, once segments exist, start time. Ranking can get smarter. The hit shape does not. A later generated answer is allowed only as text wrapped around hits the user can open. No hits, no answer.

**Export.** A separate action: share a note, or sync a note. The recorder does not call it.

---

## Phases

### 1. Memory that survives

**Outcome.** Force-quit the app, reopen it, and the note you kept is on Home. The brief and Ask use it. The audio still plays.

**Work.**

- Replace the in-memory list with a local database (SQLite is the obvious fit) behind the same controller the UI already watches.
- Write the row in the same user action as Keep, after the file is closed. If the row fails, the review screen stays up and says the note was not kept.
- On launch, load the store before Home paints its brief, so the first frame is not a flash of empty.
- Point each row at the audio path. Deleting a note deletes the file. Discard already deletes the file; keep that.

**Done when.**

- A test writes a meeting, rebuilds the controller from a fresh database, and reads the same title, shape, decisions, and actions.
- Ask and the brief run on that reloaded list and match the in-memory results for the same fixture.
- Killing the process is described in the manual check: keep a note, stop the app, reopen, the note is there.

**Not in this phase.** Transcription. Sync. Changing the visual design.

### 2. Capture you can trust

**Outcome.** A recording that is interrupted still has a defined ending. The user is never left wondering if the microphone is on.

**Work.**

- Handle audio-session interruptions: phone call, alarm, another app taking the mic. The state goes to paused or failed, the indicator matches, and the partial file is kept for review.
- App backgrounded while recording: keep recording if the platform allows it and the indicator can still be true (notification on Android, background mode on iOS), or stop cleanly and say so if it cannot. Do not record invisibly.
- Disk full and permission revoked mid-take: stop, keep the partial file, explain it on the review screen.
- Timer follows the recorder, not a widget `Timer` that drifts from the file.

**Done when.**

- The controller tests cover interruption, revoke, and failure, with a fake audio service.
- The Recording label is present in the widget test for the live state.
- A short matrix in this document's appendix, or next to the recorder, lists each interruption and the resulting state. The matrix and the tests name the same states.

**Not in this phase.** A transcript. A new navigation structure.

### 3. Words on the device

**Outcome.** After stop, the meeting has a transcript the person can read and edit, produced without a network call.

**Work.**

- Add `Transcriber` and an on-device implementation. Run it after stop, with a progress state on the review screen. The user can keep the note before transcription finishes; transcription then fills the transcript on the saved row.
- Store segments: start, end, text. Speaker labels can be "Speaker" until diarization is real. Do not invent names.
- Failure, silence, and unsupported devices: the note still saves, the transcript area says why, and the audio remains.
- Editing a segment updates the store. Ask starts finding those lines, which it already can, once they are on the meeting.

**Done when.**

- A fake transcriber test covers success, failure, and empty audio, and the meeting row matches.
- The review screen shows progress, the transcript, and the failure sentence.
- Airplane mode does not change the result of the on-device path.
- No transcript text appears in logs. A test or a review check on the transcriber's error path asserts the logged message is the error code, not the audio path's contents and not the text.

**Not in this phase.** Diarization with real names. A cloud speech API. Sending audio off the device.

### 4. Notes worth sending

**Outcome.** Each note shape produces the fields it already promises, as a draft the person edits, from the transcript they can see.

**Work.**

- `NoteDrafter` per shape. Standup yields moved / blocked / next. Client call yields ask / promise / follow-up. Interview yields role / signal / open decision. 1:1 yields need / agreement / follow-up. Decisions yields decision / owner / what slips. General yields summary / points / decisions.
- Map those into the existing summary, decisions, and actions so the brief and Ask keep working.
- The draft button is the consent if a drafter needs the network. The screen names the destination in one line. The local drafter, if one is good enough, is the default and needs no extra tap beyond Draft.
- Nothing in the draft is styled to look finished. Fields say they are editable. Keep is still the user's.

**Done when.**

- A fixture transcript for each shape produces the fields that shape names, in a unit test.
- A widget test shows the draft landing in editable fields, and Keep storing the edited text rather than the original draft.
- The network drafter is not constructed unless the user tapped the button that discloses the send.

**Not in this phase.** Auto-sending email. Writing into a CRM.

### 5. Ask and the brief, with sources

**Outcome.** An answer can be checked. A brief is made of notes that survived phase 1, and it stays quiet when there is nothing open.

**Work.**

- Extend a hit with the segment start time once segments exist. Tapping a hit opens the meeting on that line.
- Ranking: prefer exact terms in decisions and actions, then transcript. Keep the current honest empty state.
- Brief: cap stays small (a handful of actions, a few decisions). Each line names the meeting it came from. Completed actions stay out, as they do now.
- If a generated sentence is added later, it is rendered under the hits, and it is not shown when the hit list is empty.

**Done when.**

- Tests cover a hit with a timestamp, a miss, and a brief built only from open actions.
- The meeting screen can scroll to the quoted segment.
- Home with an empty store does not render an empty card full of headings.

**Not in this phase.** A chatbot transcript. Uploading the question to a model by default.

### 6. Desktop, same standard

**Outcome.** A Meet, Zoom, or Teams window recorded on the computer becomes the same kind of meeting as a phone note. The participant list does not gain Nimiteim.

**Work.**

- Keep consent and the visible recording state. Align the state names with the phone recorder so the two are reviewable side by side.
- Write an audio file locally first. Upload stays a separate, explicit action, which means the current "purge after upload" path stops being the only way a recording exists.
- Run the same transcriber and drafter interfaces. Where on-device speech is not available for that format, say so and keep the file, rather than silently uploading it.
- Share the meeting record shape. Syncing it to the phone is phase 9, not a requirement for this phase to count.

**Done when.**

- A desktop recording can be kept, reopened, and asked about on that computer, with a quote.
- A test or a documented manual check shows a capture that does not inject a participant.
- The privacy rules in the root README still hold for this client: no model key in the app, no transcript in logs.

**Not in this phase.** A bot account. Driving the Zoom client. Recording a window the user did not select.

### 7. The hour before

**Outcome.** With calendar permission, Home speaks about the next meeting. Without it, Home is unchanged.

**Work.**

- Read-only calendar access, requested from the brief, not at first launch.
- Match the next event to kept notes by title and attendees where the note has them. Show open actions and decisions from the matches, each with its source meeting.
- No match: show the event title and the Record action. Do not invent context.
- Revoking the permission removes the event and leaves the notes.

**Done when.**

- A fake calendar test covers a match, a miss, and permission denied.
- The denied state is the current Home, not an error banner that blocks Record.

**Not in this phase.** Writing events back to the calendar. Emailing attendees.

### 8. The release bar

**Outcome.** A build you would ship to someone who did not write it.

**Work.**

- App icon is the mark. The wordmark is on the first screen and nowhere else as decoration.
- Accessibility pass on Home, Recorder, Meeting, and Settings: semantics for the Recording state, contrast of mint on the plate and of body text, dynamic type that does not clip the primary button, a screen reader order that matches the visual order.
- Performance budgets, checked on a mid-range phone against the [performance budgets](#performance-budgets) table. A two-hour recording stays flat in memory because the samples are in the file, not in the UI.
- Empty, offline, and error states on the four places in the information architecture.
- Crash reports and analytics, if added, strip audio paths' filenames only if those filenames contain titles, and strip all transcript and note fields. Prefer not sending content-bearing fields at all.
- The manual script: install, record two minutes, kill the app, reopen, ask a question, find the quote.

**Done when.**

- The checklist in [Release checklist](#release-checklist) is in the pull request for the release, with each line checked or explicitly deferred.
- `flutter analyze` and `flutter test` are clean. Desktop lint is clean for the files that release touches.

### Later, and only as a choice

These are real, and they are not the next eight phases.

- **Sync.** An account backup of notes the user turns on. The note is locked on the device with a passphrase before it is sent, and the server stores that locked copy. The local store still works with sync off, and with nobody signed in. A real send needs the Supabase project in `mobile/.env` and the table in `supabase/sealed_notes.sql`.
- **Share a note.** A link or a file the user creates. Default remains private.
- **Conference.** An audio room Nimiteim hosts, which is a different promise from "we do not join your meeting." It can exist. It must not be required to record the room you are standing in.
- **Speaker names.** Diarization, then a person renaming "Speaker 2", then remembering that name on this device.
- **Follow-up draft.** An email the user copies. Sending mail is a separate permission.

---

## Engineering standards

### Design

- Material 3, from `NimiteimTheme`. New colours go through the scheme or the four brand tokens. No fresh hex values in a page.
- Spacing on a 4-point grid. Screen padding 16 or 20, not a mix of 13 and 18.
- One primary filled button per screen. Secondary actions are text or outlined.
- Motion explains state. The recording pulse is justified. A decorative animation that delays the first tap is not.
- The wordmark is the product name. There is no company line and no device line under it.
- Write the way the product already writes: short, concrete, second person. "Keep on this device." Not "Your artefact has been persisted."

### Code

- Feature folders: presentation, application, data. The recorder is the reference.
- A platform capability (microphone, files, speech, calendar, network) sits behind an interface. Tests use the fake.
- Controllers expose state, not `BuildContext`.
- No business rule that exists only in a widget. If Home and the meeting screen both need it, it lives next to `buildMeetingBrief` and `askMeetings`.
- Generated notes and search results are pure functions of their inputs wherever they can be, so they can be tested without Flutter.

### Quality

- A state machine change adds a controller test for the new transition and the failure transition.
- A new screen adds a widget test for its primary action and its empty state.
- Golden tests are welcome for the wordmark and the recording indicator once the layout settles. They are not a substitute for the behaviour tests.
- `dart format` before the tests. Analyze is clean on the files the change touches.

### Privacy and security

- Threats worth naming: a note readable by another app, a transcript in a log, a model key in the binary, a recording that continues with no indicator, a sync that turns on because a default was true.
- The local database is in app storage. Sharing it with the system share sheet is an explicit export of a note, not of the database file.
- Row Level Security is on before any cloud table holds a meeting. The client uses the anon key. Policies key off the signed-in user.
- Upload, when it exists, uses a short-lived signed URL minted by a server. The storage path is not guessable from a meeting title.
- Recording disclosure stays in the recorder, not only in a privacy policy.

### Performance budgets

| Budget | Target |
| --- | --- |
| Home interactive after process start | Under 2 seconds on a mid-range phone, after the first install's cache exists |
| Tap Start to the Recording label | Under 500 milliseconds, excluding the system permission sheet |
| Memory across a 2-hour take | Flat. The file is on disk. The UI holds a timer and a state, not the samples |
| Ask across a thousand kept meetings | A result or a miss within a frame budget the user can feel, well under a second |

If a phase would break a budget, the phase includes the fix.

---

## What we will not build

- A bot that joins Zoom, Meet, or Teams.
- A mode that records with the screen off and no indicator.
- A hardware device.
- Notes that are presented as a model's writing when a person typed them.
- A cloud account that the recorder cannot function without.
- A second product name, a company line, or a flagship device in the interface.

---

## How we know it is working

Measures that do not require reading someone's meetings:

- Share of kept recordings that still open after a process restart. Target: all of them, once phase 1 has shipped.
- Share of kept recordings that have a transcript the user did not paste. Target: the on-device path succeeds for ordinary speech, and failures are visible.
- Share of Ask responses that contain a quote. Target: all responses that claim an answer. Misses are a separate, honest state.
- Recorder sessions that end in a crash or a stuck Recording state. Target: none in the manual script, and a tested transition for every interruption in the matrix.

The qualitative check, once per phase that touches the loop: a person who did not write the feature records a ten-minute 1:1, kills the app, and finds the decision the next day without opening the audio.

---

## Release checklist

Use this on the pull request that calls a build ready.

- [ ] App icon is the mark. Display name is Nimiteim.
- [ ] Wordmark has the waveform, the lowercase name, and the dot. No extra line of text.
- [ ] Record is unreachable until the microphone permission is granted, and the prompt happens at record time.
- [ ] The live state shows the word Recording and a timer.
- [ ] Keep survives a force-quit.
- [ ] Discard removes the audio file.
- [ ] Ask with no match does not invent a sentence.
- [ ] Airplane mode still records and still opens kept notes.
- [ ] Logs from a recording session contain no transcript lines and no note text.
- [ ] No service-role key, LiveKit secret, or model key in the client binaries or the repo.
- [ ] `flutter test` and `flutter analyze` pass. Desktop lint passes for the release.
- [ ] Empty Home, failed transcription, and denied calendar permission each have a sentence and a working primary action.
- [ ] VoiceOver or TalkBack can tell that a recording is in progress without relying on colour.

---

## Where the code will move

| Concern | Home |
| --- | --- |
| Note shapes, brief, Ask | `mobile/lib/core/intelligence/` |
| Local meetings | `mobile/lib/features/memory/` — the controller stays, the list stops being the storage |
| Recorder states | `mobile/lib/features/recorder/` |
| Speech and drafting | new files beside intelligence, behind interfaces |
| Desktop capture | `src/`, growing the same states rather than a second vocabulary |
| The build order | `plan.md` |
| This design | `docs/plan.md` |

When a phase lands, update the "What you can do today" table in the root README in the same pull request. The plan and the table are not allowed to disagree.
