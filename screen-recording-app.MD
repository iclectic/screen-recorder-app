# Nimiteim Desktop — Screen Recording

## 1. Introduction

This document describes the desktop capture client for **Nimiteim**. It records a meeting on this computer without putting a bot in the call. It specifies user authentication, core application features, and notification behaviors. Sign-in still uses the AutoAdvise credential API described below.

## 2. Authentication and Session Management

### 2.1. User Login

- Users shall authenticate using their existing AutoAdvise credentials.
- The application shall integrate with the AutoAdvise authentication API to validate user credentials.

### 2.2. Session State

- The system shall detect and reflect the user's authentication state.
- If a user is not authenticated, the application shall prevent access to any core features and redirect to the login screen.

## 3. Core Application Functionalities

### 3.1. Event Listing

- Upon successful login, the user shall be presented with a list of events retrieved from the server via the API.
- Each event entry shall include:

  - Event title and scheduled time.
  - A "Record Now" action button.

### 3.2. Initiate Recording

- When the user selects "Record Now," the application shall transition to the Recording Screen.
- The Recording Screen shall present a control allowing the user to initiate screen capture.

### 3.3. Screen and Audio Capture

- Upon user confirmation, the application shall prompt the operating system’s screen-sharing interface.
- The user shall select one or more application windows or displays to record.
- The application shall concurrently capture the selected screen’s video and system audio, encoding the media into a local file format for upload (e.g., WebM or MP4).

### 3.4. Chunked Upload

- Upon stopping the recording, the user shall be prompted to upload the captured media.
- The application shall divide the recording file into manageable chunks (e.g., 5 MB per chunk).
- Chunks shall be transmitted sequentially to the API endpoint, with retry logic for any failed transfers.

## 4. Notification System

### 4.1. Meeting Reminders

- The application shall retrieve upcoming event times from the API.
- Users shall receive an in-application notification (and optional system notification) a configurable period (e.g., 5 minutes) before an event’s scheduled start time.

## 5. Error Handling and Edge Cases

- If the authentication API is unreachable, display an error message and offer to retry.
- If the recording or upload process fails at any stage, notify the user with actionable guidance (e.g., "Please check your network connection and retry.").
- Ensure partial uploads can resume from the last successful chunk.

## 6. Security and Privacy

- All API communications shall occur over HTTPS.
- Recorded files shall be stored temporarily and purged after successful upload or user cancellation.
- The application shall respect operating system permissions and prompt users for consent before initiating screen capture.

## 7. Glossary

- **API**: Application Programming Interface.
- **Chunked Upload**: Technique for splitting large files into smaller parts for transmission.
- **Recording Screen**: Interface where users control screen capture.

---
