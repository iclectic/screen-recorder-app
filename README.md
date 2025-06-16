# Screen Recorder App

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

## Security Notes
- All API calls use HTTPS in production.
- Tokens and sensitive data are never stored in plain text.

---

© 2025 Screen Recorder App Team
