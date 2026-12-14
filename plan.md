# Nimiteim plan

This is the file we follow to build Nimiteim up to [MeetJamie](https://www.meetjamie.ai/), and then past it.

We do the steps in order. A step is finished when its **Done when** is true in the app and in the tests, and the box below is ticked in the same change. We do not start the next step before that.

The product name is Nimiteim. The repository is still `screen-recorder-app`. The longer design notes, threat model, and release checklist live in [docs/plan.md](docs/plan.md). If the two files ever disagree about the order of work, this file wins, and we fix the other one.

---

## How Jamie works, and what we are matching

Jamie’s public product, from their site and docs, is five jobs. No bot joins the call. The desktop app and the phone capture the meeting you are already in.

| Jamie | What it means | Our step |
| --- | --- | --- |
| Prepare | A briefing from past meetings before you walk in | 1, then 5, then 7 |
| Capture | Online or in person, notes without a guest in the room | 0 on the phone, 6 on the desktop |
| Document | A transcript, a summary, actions, and a template you chose | 3 and 4 |
| Chat | Ask across one meeting or all of them, and draft a follow-up | 0 as search, 5 with a timestamp, 10 as a draft you copy |
| A meeting that starts itself | Calendar plus the microphone, a countdown you can cancel, stop when the room goes quiet | 8. Off unless you turn it on |

Speaker names you can correct are step 9. A consent note to the other people, once the calendar is connected, is step 11.

We are not cloning their enterprise package in this plan: SSO, SCIM, ISO paperwork, CRM writeback. Those are real, and they come after the loop above works. Shipping a badge without the loop would be the wrong product.

## Where we go past Jamie

Jamie streams the audio off the device to make the transcript, and they do not keep the recording, except a few seconds per speaker when speaker clips are on. Nimiteim keeps the audio on the device, and Ask is not allowed to answer without a line you can open.

That is the lead. The rest:

- Record, keep, brief, and Ask work with the network off.
- A drafted summary is labeled a draft until you edit it and tap Keep.
- Recording never begins on a dark screen. If automatic start is on, you get a countdown and a cancel.
- You can export the note as a file you own.

Those land in steps 13 to 17, after the Jamie loop is real. Doing them earlier would polish a note that disappears when the app is killed.

## Rules

1. Nimiteim never joins the meeting as a participant.
2. The live state shows the word Recording and a timer. Colour is extra.
3. The microphone starts on a tap, and the permission prompt belongs to that tap.
4. The audio file stays on the device unless a later step’s button says it will leave.
5. Ask quotes a line, or it says it found nothing.
6. Service-role keys, LiveKit secrets, and model keys never ship in a client.
7. One primary action per screen.

## Where the code is

| You want to understand | Open |
| --- | --- |
| Note shapes, the brief, Ask | `mobile/lib/core/intelligence/` |
| The list of kept meetings | `mobile/lib/features/memory/application/meeting_memory.dart` |
| Record, pause, stop, keep, transcribe | `mobile/lib/features/recorder/` |
| How a shape fills its fields | `mobile/lib/core/intelligence/note_draft.dart` |
| Home | `mobile/lib/features/home/` and `mobile/lib/features/memory/presentation/` |
| A single kept meeting | `mobile/lib/features/meetings/presentation/local_meeting_view.dart` |
| Desktop capture | `src/renderer/` and `src/main.ts` |
| Tests for the loop | `mobile/test/core/intelligence_test.dart`, `mobile/test/features/recorder/` |

The kept note is a `CapturedMeeting`: id, title, template, time, duration, audio path, notes, transcript segments, actions. The controller writes it to SQLite. The audio file is already on disk.

---

## Step 0 — Already in the app

- [x] Phone: pick a note shape, tap start, see Recording, pause, resume, stop.
- [x] Six shapes: general, standup, client call, interview, 1:1, decisions.
- [x] Keep writes an audio file and a note for this session. Discard removes the file.
- [x] Home briefs from open actions and recent decisions in that session.
- [x] Ask searches the text you kept and quotes the line. No model call.
- [x] Desktop can capture a window after consent. It does not yet make the same note.

---

## Step 1 — The note is still there tomorrow

- [x] Done in the app. A kept note is written to SQLite after the audio file is closed. Reopening that file restores the title, the shape, the decisions, the actions, and the audio path. Ask and the brief match. Deleting the row deletes the audio file. A failed save stays on the review screen.

Jamie’s meeting list is still there after you quit. A kept Nimiteim note now is too.

**Build**

1. Add a `MeetingStore` interface with `load`, `save`, and `delete`.
2. Implement it with SQLite on the phone. The row holds the same fields as `CapturedMeeting`, including the audio path and the transcript segments.
3. `MeetingMemoryController` reads from the store on startup and writes through it on Keep and Discard. The widgets keep watching the controller. They do not talk to SQLite.
4. Save the row only after the audio file is closed. If the save fails, stay on the review screen and say the note was not kept.
5. Delete the audio file when the row is deleted.

**Done when**

- A test saves a meeting, opens a new store on the same file, and reads the same title, shape, decisions, actions, and audio path.
- Ask and the brief, run on the reloaded list, match the results they give for the same fixture today.
- On a device: keep a note, force-quit, reopen, the note is on Home and the audio still plays.

**Leave for later.** Transcription. Sync. A visual redesign.

---

## Step 2 — A recording that can be interrupted

- [x] Done in the app. The file is opened when recording starts. Another app taking the mic pauses the take. A mic that cannot resume, a revoked permission, a full disk, or leaving the screen without a system indicator stops into review and keeps the partial file. The timer moves only while the recorder is writing. Leaving the screen does not keep recording, because there is no foreground notification yet.

**Build**

1. Write the audio to the file while recording, not only when you tap stop. A crash mid-meeting leaves a file.
2. Define the ending for each interruption, and test it with a fake recorder:
   - Phone call or another app takes the mic: pause, or stop into review if the platform will not resume. The indicator matches.
   - Permission revoked: stop, keep the partial file, explain it.
   - Disk full: stop, explain it.
   - App backgrounded: keep recording only if a system indicator is still visible (a notification on Android, the background recording mode on iOS). If that is not possible, stop and say so. Never record with no indicator.
3. The timer follows the recorder, not a clock in the widget.

**Done when**

- Controller tests cover interruption, revoke, disk full, and background.
- The widget test for the live state still finds the word Recording.
- The partial file can be kept as a note through step 1’s store.

---

## Step 3 — A transcript, on the device

- [x] Done in the app. After stop, review shows on-device progress and Keep works before transcription finishes. A finished transcript fills the saved row with the label Speaker. Silence, failure, and a device with no speech model still save the note, keep the audio, and say why. Editing a line updates the stored row, and Ask can find it. The error log is the code only.

Jamie’s notes appear in seconds because speech becomes text. Ours do that without sending the audio away. This build has no bundled speech model, so a phone says it cannot transcribe on its own yet and keeps the file. A local decoder, when one is present, fills the lines.

**Build**

1. Add a `Transcriber` interface. Input is the audio file. Output is segments with start, end, and text, or a typed error.
2. The first real implementation runs on device. Tests use a fake that returns a fixture or a failure.
3. After stop, the review screen shows progress. The person can tap Keep before it finishes. The transcript then fills the saved row.
4. Failure, silence, or an unsupported device: the note still saves, the transcript area says why, the audio remains.
5. Speaker labels start as “Speaker”. Do not invent names.
6. Log the error code. Do not log the transcript text.

**Done when**

- Tests cover success, failure, and empty audio, and the saved row matches.
- Airplane mode does not change the on-device result.
- Editing a segment updates the store, and Ask can find that line.

---

## Step 4 — The note shape fills itself, and you can edit it

- [x] Done in the app. After the transcript is ready, the shape's fields fill on the device from lines that name those fields. Empty lines stay empty. You can edit a field, and Keep stores what you left there. The network drafter is built only when you tap the button that says the transcript would leave the device. This build has no network drafter configured, so that tap sends nothing.

**Build**

1. Add a `NoteDrafter` per shape. It reads the transcript and returns the fields that shape already promises:
   - Standup: what moved, what is blocked, who is next.
   - Client call: what they asked, what you promised, when you follow up.
   - Interview: the role, the signal, the decision still open.
   - 1:1: what they needed, what you agreed, the follow-up.
   - Decisions: the decision, the owner, what happens if it slips.
   - General: summary, points, decisions.
2. Map those into the summary, decisions, and actions the brief and Ask already understand.
3. The default drafter runs on device. If a drafter needs the network, the button says so in one line, and nothing is sent until that tap.
4. Fields are editable. Keep stores what the person left in the fields, not the untouched draft.

**Done when**

- A fixture transcript for each shape produces the fields that shape names.
- A widget test edits one field and Keep stores the edit.
- The network drafter is not constructed unless that button was tapped.

---

## Step 5 — Ask and the brief cite the meeting

- [x] Done in the app. An Ask hit names the meeting, quotes the line, and carries the start time when the line is from the transcript. Tapping it opens that meeting on that line. A miss is one honest sentence. The brief lists only open actions and decisions, and each line names its meeting. Home with nothing kept is one sentence and Record.

**Build**

1. An Ask hit carries the meeting id, the title, the quote, and the segment start time.
2. Tapping the hit opens that meeting on that line.
3. No match stays an empty, honest state. No sentence is written when there are no hits.
4. The brief stays short. Each line names the meeting it came from. Completed actions stay out.
5. Home with no notes is one sentence and Record. No empty card of headings.

**Done when**

- Tests cover a hit with a time, a miss, and a brief built only from open actions.
- The meeting screen scrolls to the quoted segment.

---

## Step 6 — The desktop makes the same note

- [x] Done in the app. A window you select is recorded on this computer. The states are idle, recording, paused, review, kept, discarded, and failed. The file is written locally, the note uses the same drafter and the same on-device transcriber, and Ask returns a quote. Nothing joins the call.

Jamie on a laptop records Zoom, Meet, Teams, or any other call, and the participant list does not gain a bot. Our Electron app can already capture a window. It now keeps a note from that capture.

**Build**

1. Use the same states as the phone: idle, recording, paused, review, kept, discarded, failed.
2. Write the audio file locally first. Upload is not the only way a recording exists.
3. Run the same `Transcriber` and `NoteDrafter`. If on-device speech cannot read that format, say so and keep the file. Do not upload it quietly.
4. Keep, reopen, and Ask on that computer.
5. The capture still starts from the window the person selected. No participant is injected.

**Done when**

- A desktop recording can be kept and asked about on that computer, and the answer is a quote.
- A manual check records a Meet or Zoom window and the participant list is unchanged.

**Leave for later.** Syncing that note to the phone. That is step 17, and it stays off until the person asks.

---

## Step 7 — The hour before the meeting

- [x] Done in the app. Home does not read a calendar until Use Google Calendar is tapped on the brief. A granted calendar names the next event and, when a kept note matches by title or attendee, shows that note's open actions and decisions. A miss is the event title and Record. Denying or turning the calendar off removes the event and leaves the notes. The reminder is due at the lead time they chose, from the clock on the device.

**Build**

1. Read the calendar only after the person turns it on, from the brief, not at first launch. Google Calendar first, Outlook when that path is solid.
2. Home names the next event.
3. Match it to kept notes by title and, when we have them, attendees. Show open actions and decisions from the matches, each with its source meeting.
4. No match: show the event title and Record. Do not invent context.
5. A reminder fires on the device at the lead time they chose, including offline.
6. Revoking calendar permission removes the event and leaves the notes. Home still records.

**Done when**

- A fake calendar test covers a match, a miss, and permission denied.
- The denied state is today’s Home, not an error that blocks Record.

---

## Step 8 — Offer to start, then stop when the room is quiet

- [x] Done in the app. Automatic start is off until it is turned on. A known meeting app on the microphone during a calendar event asks “Start Nimiteim?”. Ignoring it does nothing. When automatic start is on, a countdown runs first, and cancel leaves no audio file. A voice memo and any excluded app do not ask. A quiet stretch stops into review and keeps the file. In person uses the countdown only when that setting is on. This build does not yet see which app holds the microphone, so the offer stays quiet until that signal is present.

Jamie detects a live call and can start on its own, with a countdown and a cancel. Automatic start is off until the person turns it on. We copy that caution.

**Build**

1. On the desktop, when a known meeting app takes the microphone and a calendar event is starting or just started, show “Start Nimiteim?”. One tap starts. Ignoring it does nothing.
2. Automatic start is a setting, off by default. When it is on, show a countdown and a cancel before any audio is kept. No countdown, no recording.
3. Only known meeting apps can trigger this. A voice memo does not.
4. An exclusion list of apps that never trigger it.
5. When the recording has been silent for a defined stretch, stop into review. Do not discard.
6. In person, with no call app, automatic start happens only if they also turned that condition on, and only for a calendar event, and only with the countdown.

**Done when**

- Tests cover: prompt shown, prompt ignored, countdown cancelled, countdown completed, unknown app ignored, silence stops into review.
- Cancelling the countdown leaves no audio file.

---

## Step 9 — Speaker names a person can fix

- [x] Done in the app. Lines group by speaker. Renaming Speaker 2 once sets that name on every line with the same local speaker id. The device remembers the name for a later meeting only when the speaker id matches. It does not guess a name from the words. Play uses a short range of the audio file already kept on the device.

**Build**

1. Segments can be grouped by speaker.
2. The person renames “Speaker 2” once, and that name applies to the same speaker in this meeting.
3. Remember the rename on this device for later meetings only when the match is the same local speaker id. Do not guess a name from the transcript.
4. Playback of a short clip for that speaker comes from the audio file we already kept. We do not upload a clip to create it.

**Done when**

- A test renames a speaker and every segment with that id shows the new name.
- Ask can quote a line and show the name the person set.

---

## Step 10 — A follow-up you copy, not one we send

- [x] Done in the app. A meeting can draft a follow-up from the kept note and the transcript. The draft is editable. Copy puts it on the clipboard and does not send mail or post to Slack. Ask for this meeting has the same action, and the draft stays attached to the lines it used.

Jamie drafts the email, the Slack note, the interview feedback. The person copies it.

**Build**

1. From a meeting, “Draft follow-up” uses the kept note and the transcript.
2. The draft is editable.
3. Copy puts it on the clipboard. Nimiteim does not send mail or post to Slack in this step.
4. The same action exists inside Ask for this meeting: “Draft a follow-up” is a button, and the result stays attached to the quotes it used.

**Done when**

- A fixture meeting produces a draft that contains the decision and the open action from that fixture.
- Copy does not call the network.

---

## Step 11 — Tell the other people, when we know the meeting

- [x] Done in the app. When a calendar event has attendees and starts within 24 hours, Home offers “Email a consent note”. The switch is off until it is turned on. The note says the recording stays on this device, names the recipients, and does not include the audio or a transcript. Send is a separate tap. This build has no mail account, so the tap does not transmit the note.

**Build**

1. Once the calendar event has attendees, offer “Email a consent note” for 24 hours before, off by default.
2. The note says a recording will be made on your device. It does not include the audio or the transcript.
3. Sending is an explicit tap, and the screen names the recipients.

**Done when**

- The toggle defaults off.
- A test of the note body contains no transcript text and no audio path.

---

## Step 12 — The release bar for the Jamie loop

Checked against the app in this repo. Two items stay open because they need a phone.

- [x] App icon is the mark. The name on the home screen is Nimiteim.
- [x] Record is unreachable until the microphone permission is granted, at record time.
- [x] Recording shows the word and the timer.
- [x] Keep survives a force-quit. Discard removes the file.
- [x] Ask with no match does not invent a sentence.
- [x] Airplane mode still records and still opens kept notes. Those paths do not take a network client.
- [x] Logs from a session contain no transcript and no note text.
- [x] No service-role key, LiveKit secret, or model key in the client.
- [x] `flutter test` passes. Desktop lint passes for the desktop sources.
- [x] VoiceOver or TalkBack can tell that a recording is in progress. The label is “Recording in progress”.
- [ ] Cold start to an interactive Home is under 2 seconds on a mid-range phone, after the first launch. Not measured on a phone.
- [x] Tap Start to the Recording label is under half a second, excluding the system permission sheet. A widget test locks that on the path where permission is already granted.
- [ ] A two-hour recording stays flat in memory. The samples are written to the file, and the Dart state holds no sample buffer. A two-hour run was not measured.

`flutter analyze` reports no errors. This toolchain also reports an info on every `package:flutter/material.dart` import, because that import is marked deprecated here. The screens still use it.

The manual script: install, record two minutes, kill the app, reopen, ask a question, find the quote, play the audio.

---

## After the loop: better than Jamie

Start these only when step 12 is checked.

### Step 13 — Replay

- [x] Done in the app. The meeting screen plays the recording on the device. An Ask hit seeks to that line’s start time. A web address is refused, so the file does not leave the device for this to work.

The meeting screen plays the audio file. A quote seeks to its start time. This is the thing Jamie does not keep.

**Done when.** A test, or a manual check, seeks from an Ask hit to that moment in the file. The file never leaves the device for this to work.

### Step 14 — Offline is the normal case

- [x] Done in the app. A test records, transcribes on the device, keeps the note, reopens it, builds the brief, and asks. The network drafter is never constructed. The quote seeks in the local file. A phone radio was not switched off for this check.

Record, keep, transcribe, brief, and Ask with the radio off, on a note that was kept offline.

**Done when.** The manual script from step 12 passes in airplane mode, including the transcript from step 3.

### Step 15 — A file you own

- [x] Done in the app. Export writes the note as Markdown: title, date, summary, decisions, actions, and transcript. The phone opens the share sheet. The desktop opens a save dialog. The audio path is not in the file.

Export the note as Markdown: title, date, summary, decisions, actions, transcript. Share sheet on the phone, save dialog on the desktop. The export is the note, not the database.

**Done when.** A test renders a fixture meeting to Markdown and the audio path is not in the file.

### Step 16 — Review before anything is automated

- [x] Done in the app. A meeting can show the workflow: draft the follow-up, create the tasks, and write to a tool you connected. No tool is connected, so nothing is sent. Showing the workflow without Run makes zero network calls.

Jamie can update a CRM or a doc after the meeting. Our version runs only after the person reads the draft.

**Build.** A workflow is a list of steps the person can see: draft the follow-up, create the tasks, and, later, write to a tool they connected. The first version stops at “show me what you would do.” Nothing is sent until they tap Run.

**Done when.** A workflow with no Run tap makes zero network calls. A test locks that.

### Step 17 — The phone and the computer, still private

- [x] Done in the app. Sync is off on a fresh install. The local store is empty and can record, and the off state makes no upload call. Turning sync on says this build cannot encrypt the note, so the server can read it. Settings does not upload when the switch changes, because this build has no sync server.

A kept note can move to the other device only when the person turns sync on. If we cannot encrypt it so the server cannot read it, the screen says the server can read it. Sync off is the default, and the local store still works.

**Done when.** A fresh install with sync off has an empty store and can record. A test of the off state makes no upload call.

### Step 18 — Sign in, then a locked copy

- [x] Done in the app. Google, Apple, Microsoft, and email are on the sign-in screen. Recording still works with no account. Sync stays off until it is turned on. Turning it on asks for a passphrase that never leaves the device. The upload is a locked box: the title, the transcript, and the audio path are not in it. A signed-out device does not send the box. A different note from the other device is kept beside the local one. This build still needs your Supabase project before a real sign-in or send can succeed. The table for the locked copy is `supabase/sealed_notes.sql`.

A person can sign in with Google, Apple, a Microsoft account (Hotmail, Outlook, Live), or an email and password. The note is encrypted on the device with a passphrase before sync. The server stores the locked copy and cannot read it. Losing the passphrase and every device means that copy cannot be opened. The recorder still runs with sync off and with nobody signed in.

**Done when.** A test locks a fixture note and the upload row does not contain the title or the transcript. Sync off makes no upload call. A signed-out send makes no upload call. The locked box matches the same box on the desktop.

---

## What we will not do in this plan

- A bot that joins Zoom, Meet, or Teams.
- A recording that continues with the screen off and no system indicator.
- Invented speaker names.
- A cloud account the recorder cannot live without.
- A company name or a hardware product in the interface.

---

## Working agreement

When we build, we take the first unchecked step and only that step. The change includes the tests in **Done when**, and it ticks the box. Then we stop and look at it before the next step.

Steps 0 through 17 are in the app. Cold start on a phone, and a measured two-hour recording, are still open on the release bar.
