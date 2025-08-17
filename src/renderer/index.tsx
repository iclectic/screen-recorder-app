import React, { useState, useEffect, useCallback, useRef } from 'react';
import { createRoot } from 'react-dom/client';
import Login from './components/Login';
import { login as apiLogin, logout as apiLogout, AuthResponse } from './api/auth';
// Access ipcRenderer via contextBridge (window.electron.ipcRenderer)
declare global {
  interface Window {
    electron: {
      ipcRenderer: {
        invoke: (...args: unknown[]) => Promise<unknown>;
        send: (channel: string, ...args: unknown[]) => void;
        on: (channel: string, listener: (...args: unknown[]) => void) => void;
      };
    };
  }
}

import { fetchEvents, Event as AdviseEvent } from './api/events';
import EventList from './components/EventList';
import RecordingScreen from './components/RecordingScreen';
import ActiveRecording from './components/ActiveRecording';
import UploadDialog from './components/UploadDialog';
import NotificationSettings from './components/NotificationSettings';

const TOKEN_KEY = 'autoadvise_token';
const TOKEN_ACCOUNT = 'autoadvise_user';

const SESSION_TIMEOUT_MS = 15 * 60 * 1000; // 15 minutes

const ipc = window.electron?.ipcRenderer;

const App = () => {
  // Authentication state
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | undefined>();
  const [token, setToken] = useState<string | null>(null);
  const [username, setUsername] = useState<string | null>(null);
  const [timeoutMsg, setTimeoutMsg] = useState<string | null>(null);

  // Events state
  const [events, setEvents] = useState<AdviseEvent[]>([]);
  const [eventsLoading, setEventsLoading] = useState(false);
  const [eventsError, setEventsError] = useState<string | null>(null);
  const [recordingEventId, setRecordingEventId] = useState<string | null>(null);
  const [, setRecordingElapsed] = useState(0);
  const [, setIsRecording] = useState(false);
  const [activeStream, setActiveStream] = useState<MediaStream | null>(null);
  const [isSelfCapture, setIsSelfCapture] = useState(false);
  const [recordedBlob, setRecordedBlob] = useState<Blob | null>(null);
  const [showUpload, setShowUpload] = useState(false);
  const [reminderMinutes, setReminderMinutes] = useState(5);
  const [mediaRecorder, setMediaRecorder] = useState<MediaRecorder | null>(null);
  const [isPaused, setIsPaused] = useState(false);

  // Refs
  const timeoutRef = useRef<number | null>(null);
  const recordingTimerRef = useRef<NodeJS.Timeout | null>(null);
  const reminderTimeouts = useRef<NodeJS.Timeout[]>([]);

  // On mount, try to load token from secure store
  async function setUserDetails() {
    if (window.electron?.ipcRenderer) {
      try {
        const storedToken = (await window.electron.ipcRenderer.invoke(
          'get-token',
          TOKEN_ACCOUNT
        )) as string | null;
        if (storedToken) setToken(storedToken);

        const storedUser = (await window.electron.ipcRenderer.invoke('get-username')) as
          | string
          | null;
        if (storedUser) setUsername(storedUser);
      } catch (err) {
        console.error('Error loading user details:', err);
      }
    }
  }

  // Handle pause recording
  const handlePauseRecording = useCallback(() => {
    if (mediaRecorder && mediaRecorder.state === 'recording') {
      mediaRecorder.pause();
      setIsPaused(true);
      if (recordingTimerRef.current) clearInterval(recordingTimerRef.current);
    }
  }, [mediaRecorder]);

  // Handle resume recording
  const handleResumeRecording = useCallback(() => {
    if (mediaRecorder && mediaRecorder.state === 'paused') {
      mediaRecorder.resume();
      setIsPaused(false);
      // Restart timer
      recordingTimerRef.current = setInterval(() => {
        setRecordingElapsed((prev: number) => prev + 1);
      }, 1000) as unknown as NodeJS.Timeout;
    }
  }, [mediaRecorder]);

  // Handle IPC events for toolbar controls
  useEffect(() => {
    setUserDetails();
    if (!ipc) return;

    const pauseHandler = () => handlePauseRecording();
    const resumeHandler = () => handleResumeRecording();
    const stopHandler = () => {
      if (mediaRecorder && mediaRecorder.state !== 'inactive') {
        mediaRecorder.stop();
      }
      if (activeStream) {
        activeStream.getTracks().forEach((track) => track.stop());
      }
      setActiveStream(null);
      setRecordingEventId(null);
      setIsRecording(false);
    };

    ipc.on('toolbar-pause', pauseHandler);
    ipc.on('toolbar-resume', resumeHandler);
    ipc.on('toolbar-stop', stopHandler);

    return () => {
      // Since removeListener doesn't exist in the type definition, we need a different approach
      // We can't properly remove listeners with the current interface, but in a real app
      // we would modify the preload script to expose the removeListener method
      // This is a temporary workaround for TypeScript compatibility
    };
  }, [handlePauseRecording, handleResumeRecording, ipc, mediaRecorder, activeStream]);

  // --- Session Timeout and Auto-Logout ---
  useEffect(() => {
    if (!token) return;

    function handleActivity() {
      // Reset the timer on any user activity
      if (timeoutRef.current) clearTimeout(timeoutRef.current);
      timeoutRef.current = window.setTimeout(() => {
        setToken(null);
        setUsername(null);
        setTimeoutMsg('Session timed out due to inactivity. Please log in again.');
        sessionStorage.removeItem(TOKEN_KEY);
        sessionStorage.removeItem('autoadvise_user');
      }, SESSION_TIMEOUT_MS);
    }

    // List of events that indicate user activity
    const events = ['mousemove', 'mousedown', 'keydown', 'touchstart', 'scroll'];
    events.forEach((evt) => window.addEventListener(evt, handleActivity));
    handleActivity(); // Start timer on mount

    return () => {
      if (timeoutRef.current) clearTimeout(timeoutRef.current);
      events.forEach((evt) => window.removeEventListener(evt, handleActivity));
    };
  }, [token]);

  // Fetch events after login
  useEffect(() => {
    if (!token) {
      setEvents([]);
      return;
    }
    setEventsLoading(true);
    setEventsError(null);
    fetchEvents()
      .then(setEvents)
      .catch(() => setEventsError('Failed to fetch events'))
      .finally(() => setEventsLoading(false));
  }, [token]);

  // --- Render Event List after login ---
  // Detect authentication state changes and session persistence
  useEffect(() => {
    const storedToken = sessionStorage.getItem(TOKEN_KEY);
    const storedUsername = sessionStorage.getItem('autoadvise_user');
    if (storedToken && storedUsername) {
      setToken(storedToken);
      setUsername(storedUsername);
    }
  }, []);

  // Session timeout logic
  useEffect(() => {
    if (token) {
      const resetTimeout = () => {
        if (timeoutRef.current) {
          window.clearTimeout(timeoutRef.current);
        }
        timeoutRef.current = window.setTimeout(() => {
          setTimeoutMsg('Session timed out due to inactivity. Please log in again.');
          handleLogout();
        }, SESSION_TIMEOUT_MS);
      };
      // Listen for user activity
      const events = ['mousemove', 'keydown', 'mousedown', 'touchstart'];
      events.forEach((event) => window.addEventListener(event, resetTimeout));
      resetTimeout();
      return () => {
        if (timeoutRef.current) window.clearTimeout(timeoutRef.current);
        events.forEach((event) => window.removeEventListener(event, resetTimeout));
      };
    }
  }, [token]);

  const handleLogin = async (username: string, password: string) => {
    setLoading(true);
    setError(undefined);
    try {
      const res: AuthResponse = await apiLogin(username, password);
      setToken(res.token);
      setUsername(res.username);
      if (window.electron && window.electron.ipcRenderer) {
        window.electron.ipcRenderer.invoke('save-token', TOKEN_ACCOUNT, res.token);
        window.electron.ipcRenderer.invoke('save-username', res.username);
      }
    } catch (err: unknown) {
      if (err instanceof Error) {
        setError(err.message || 'Login failed');
      } else {
        setError('Login failed');
      }
    } finally {
      setLoading(false);
    }
  };

  const handleLogout = async () => {
    await apiLogout();
    setToken(null);
    setUsername(null);
    if (window.electron && window.electron.ipcRenderer) {
      window.electron.ipcRenderer.invoke('delete-token', TOKEN_ACCOUNT);
      window.electron.ipcRenderer.invoke('delete-username');
    }
  };

  // Poll for events every 60 seconds
  useEffect(() => {
    let pollInterval: NodeJS.Timeout | null = null;
    const fetchAndSet = () => {
      if (token) {
        setEventsLoading(true);
        setEventsError(null);
        fetchEvents()
          .then(setEvents)
          .catch(() => setEventsError('Failed to fetch events'))
          .finally(() => setEventsLoading(false));
      } else {
        setEvents([]);
      }
    };
    fetchAndSet();
    if (token) {
      pollInterval = setInterval(fetchAndSet, 60000);
    }
    return () => {
      if (pollInterval) clearInterval(pollInterval);
    };
  }, [token]);

  // Schedule meeting reminders
  useEffect(() => {
    // Clear old timeouts
    reminderTimeouts.current.forEach((t: NodeJS.Timeout) => clearTimeout(t));
    reminderTimeouts.current = [];
    if (!events.length || !('Notification' in window)) return;
    // Request permission if needed
    if (Notification.permission === 'default') {
      Notification.requestPermission();
    }
    const now = Date.now();
    events.forEach((event) => {
      const eventTime = new Date(event.scheduledTime).getTime();
      const notifyTime = eventTime - reminderMinutes * 60 * 1000;
      if (notifyTime > now) {
        const timeout = setTimeout(() => {
          // In-app notification
          alert(`Reminder: "${event.title}" starts in ${reminderMinutes} minutes!`);
          // System notification
          if (Notification.permission === 'granted') {
            new Notification('Meeting Reminder', {
              body: `${event.title} starts in ${reminderMinutes} minutes.`,
            });
          }
        }, notifyTime - now);
        reminderTimeouts.current.push(timeout);
      }
    });
    return () => {
      reminderTimeouts.current.forEach((t: NodeJS.Timeout) => clearTimeout(t));
      reminderTimeouts.current = [];
    };
  }, [events, reminderMinutes]);

  const handleRecord = (eventId: string) => {
    setRecordingEventId(eventId);
  };

  const handleCancelRecording = () => {
    setRecordingEventId(null);
  };

  const handleStartRecording = async (options: {
    displayMediaOptions: DisplayMediaStreamOptions;
    audioSource: 'system' | 'mic' | 'both' | 'none';
  }) => {
    try {
      console.log('Start screen recording with options:', options);
      
      let stream: MediaStream;
      
      // Check if we have a custom source ID (from ApplicationPicker)
      const videoConstraints = options.displayMediaOptions.video;
      const hasCustomSource = videoConstraints && 
        typeof videoConstraints === 'object' && 
        'mandatory' in videoConstraints &&
        (videoConstraints as { mandatory?: { chromeMediaSourceId?: string } }).mandatory?.chromeMediaSourceId;
      
      if (hasCustomSource) {
        // Use getUserMedia with the specific source constraints for Electron
        stream = await navigator.mediaDevices.getUserMedia({
          audio: options.displayMediaOptions.audio || false,
          video: videoConstraints
        });
        console.log('Successfully got stream from custom source:', stream);
      } else {
        // Fall back to standard getDisplayMedia for browser compatibility
        stream = await navigator.mediaDevices.getDisplayMedia(options.displayMediaOptions);
        console.log('Successfully got display media stream:', stream);
      }
      setActiveStream(stream);
      // Detect if the stream is capturing our own app window (self-capture)
      // This is a best-effort check using the video track label
      const videoTrack = stream.getVideoTracks()[0];
      const label = videoTrack?.label?.toLowerCase() || '';
      // Common Electron window labels: 'screen', 'window', or app name
      // You may want to adjust this logic for your actual app label
      const selfKeywords = ['screen recorder app', 'electron', 'window', 'screen'];
      const isSelf = selfKeywords.some((keyword) => label.includes(keyword));
      setIsSelfCapture(isSelf);
      // Show recording toolbar window
      ipc?.invoke('show-recording-toolbar');
      setRecordingElapsed(0);
      if (recordingTimerRef.current) clearInterval(recordingTimerRef.current);
      recordingTimerRef.current = window.setInterval(() => {
        setRecordingElapsed((prev: number) => {
          const next = prev + 1;
          ipc?.send('update-toolbar-timer', next, label);
          return next;
        });
      }, 1000) as unknown as NodeJS.Timeout;
      ipc?.send('update-toolbar-timer', 0, label);
      // Setup MediaRecorder for pause/resume
      const recorder = new MediaRecorder(stream);
      setMediaRecorder(recorder);
      setIsPaused(false);
      recorder.start();
      // You can add event listeners for dataavailable, stop, etc. here if needed
    } catch (error) {
      console.error('Screen recording failed:', error);
      alert(
        `Could not start screen recording: ${
          error instanceof Error ? error.message : 'Unknown error'
        }`
      );
      setRecordingEventId(null);
    }
  };

  // Pause/Resume handlers are defined above using useCallback

  const handleRecordingStop = (blob: Blob) => {
    setRecordedBlob(blob);
    setActiveStream(null);
    setRecordingEventId(null);
    ipc?.invoke('hide-recording-toolbar');
    if (recordingTimerRef.current) clearInterval(recordingTimerRef.current);
    setRecordingElapsed(0);
    setShowUpload(true);
    // Optionally: trigger download
    // const url = URL.createObjectURL(blob);
    // const a = document.createElement('a');
    // a.href = url;
    // a.download = 'recording.webm';
    // a.click();
    // URL.revokeObjectURL(url);
  };

  const handleRecordingCancel = () => {
    if (activeStream) {
      activeStream.getTracks().forEach((track) => track.stop());
    }
    setActiveStream(null);
    setRecordingEventId(null);
    ipc?.invoke('hide-recording-toolbar');
    if (recordingTimerRef.current) clearInterval(recordingTimerRef.current);
    setRecordingElapsed(0);
  };

  if (!token) {
    return (
      <>
        <Login onLogin={handleLogin} error={error || timeoutMsg || undefined} loading={loading} />
        {timeoutMsg && (
          <div style={{ color: 'red', textAlign: 'center', marginTop: 12 }}>{timeoutMsg}</div>
        )}
      </>
    );
  }

  // If actively recording, show ActiveRecording
  if (activeStream) {
    return (
      <ActiveRecording
        stream={activeStream}
        onStop={handleRecordingStop}
        onCancel={handleRecordingCancel}
        onPause={handlePauseRecording}
        onResume={handleResumeRecording}
        isPaused={isPaused}
        isSelfCapture={isSelfCapture}
      />
    );
  }

  // After recording, prompt for upload
  if (showUpload && recordedBlob) {
    return (
      <UploadDialog
        file={
          recordedBlob instanceof File
            ? recordedBlob
            : new File([recordedBlob], 'recording.webm', {
                type: recordedBlob.type || 'video/webm',
              })
        }
        onClose={() => {
          setShowUpload(false);
          // Purge the temporary recording blob after upload or user cancellation
          if (recordedBlob) {
            if (
              typeof recordedBlob !== 'string' &&
              'close' in recordedBlob &&
              typeof recordedBlob.close === 'function'
            ) {
              // For FileSystemFileHandle or similar, close explicitly
              recordedBlob.close();
            }
          }
          setRecordedBlob(null);
        }}
      />
    );
  }

  // Main App Rendering

  return (
    <div>
      {timeoutMsg && (
        <div style={{ color: 'red', margin: 16, textAlign: 'center', fontWeight: 600 }}>
          {timeoutMsg}
        </div>
      )}
      {!token ? (
        <Login onLogin={handleLogin} error={error} loading={loading} />
      ) : (
        <>
          <div style={{ margin: 24, textAlign: 'right' }}>
            {username && <div style={{ marginBottom: 8 }}> Welcome, {username}</div>}
            <button
              onClick={handleLogout}
              style={{ padding: '8px 16px', background: '#eee', border: 'none', borderRadius: 4 }}
            >
              Logout
            </button>
          </div>
          {/* Event List */}
          <div style={{ maxWidth: 900, margin: '0 auto' }}>
            <h2 style={{ marginBottom: 0 }}>Upcoming Events</h2>
            <NotificationSettings
              minutesBefore={reminderMinutes}
              onChange={(minutes) => setReminderMinutes(minutes)}
            />
            {eventsLoading && <div>Loading events...</div>}
            {eventsError && <div style={{ color: 'red' }}>{eventsError}</div>}
            <EventList events={events} onRecord={handleRecord} />
          </div>
        </>
      )}
      {/* If actively recording, show ActiveRecording */}
      {activeStream && (
        <ActiveRecording
          stream={activeStream}
          onStop={handleRecordingStop}
          onCancel={handleRecordingCancel}
          onPause={handlePauseRecording}
          onResume={handleResumeRecording}
          isPaused={isPaused}
        />
      )}
      {/* After recording, prompt for upload */}
      {showUpload && recordedBlob && (
        <UploadDialog
          file={
            recordedBlob instanceof File
              ? recordedBlob
              : new File([recordedBlob], 'recording.webm', {
                  type: recordedBlob.type || 'video/webm',
                })
          }
          onClose={() => {
            setShowUpload(false);
            // Purge the temporary recording blob after upload or user cancellation
            if (recordedBlob) {
              if (
                typeof recordedBlob !== 'string' &&
                'close' in recordedBlob &&
                typeof recordedBlob.close === 'function'
              ) {
                // For FileSystemFileHandle or similar, close explicitly
                recordedBlob.close();
              }
            }
            setRecordedBlob(null);
          }}
        />
      )}
      {/* If "Record Now" was clicked, show the recording screen */}
      {recordingEventId && (
        <RecordingScreen
          eventTitle={events.find((e) => e.id === recordingEventId)?.title || 'Event'}
          onCancel={handleCancelRecording}
          onStart={handleStartRecording}
        />
      )}
    </div>
  );
};

const container = document.getElementById('root');

if (!container) {
  throw new Error('Root container not found');
}

const root = createRoot(container);
root.render(<App />);
