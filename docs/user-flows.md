# User Interface Flows

## 1. Login Flow
- User opens the app.
- Login screen prompts for username and password.
- On successful login, token and username are securely stored.
- On failure, an error dialog is shown.

## 2. Event List and Reminders
- After login, user sees a list of upcoming events.
- User can configure notification timing in settings.
- App schedules reminders for upcoming meetings.

## 3. Start Recording
- User clicks "Record" on an event.
- App prompts for consent to record.
- If audio is selected, app prompts for microphone permission.
- User selects screen/window to record.
- Recording begins; a blinking red dot and status indicate active recording.

## 4. Recording Controls
- User can pause, resume, or stop recording.
- On stop, recording is saved in memory.
- On cancel, recording is purged.

## 5. Upload Flow
- After recording, upload dialog appears.
- User uploads recording in chunks, with progress and retry logic.
- On success, recording is purged from memory.
- On error, user can retry or cancel, which purges the recording.

## 6. Logout
- User can log out at any time, which clears session and secure token storage.

---

For detailed error dialogs and edge cases, see the API Reference and Error Handling sections.
