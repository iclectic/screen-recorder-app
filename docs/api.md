# API Reference

## Authentication
### POST /login
- **Description:** Authenticate user with username and password.
- **Request:**
  - `username`: string
  - `password`: string
- **Response:**
  - `token`: string
  - `username`: string
- **Error Codes:**
  - `401`: Invalid credentials

### POST /logout
- **Description:** Log out user, revoke token.
- **Request:** None
- **Response:** Success message

## Events
### GET /events
- **Description:** Fetch upcoming events for the user.
- **Response:**
  - `events`: Array of event objects
- **Error Codes:**
  - `401`: Unauthorized (invalid or expired token)

## Upload
### POST /upload (Chunked)
- **Description:** Upload recording in 5MB chunks.
- **Request:**
  - `fileId`: string
  - `chunk`: binary (Blob)
  - `chunkIndex`: number
- **Response:** Success message
- **Error Codes:**
  - `400`: Bad request (invalid chunk)
  - `401`: Unauthorized
  - `500`: Server error

### POST /upload/complete
- **Description:** Complete the upload process for a file.
- **Request:**
  - `fileId`: string
- **Response:** Success message

## Error Codes
| Code | Meaning                  |
|------|--------------------------|
| 400  | Bad Request              |
| 401  | Unauthorized             |
| 500  | Internal Server Error    |

---

*Note: In development, APIs are mocked. In production, all endpoints must use HTTPS.*
