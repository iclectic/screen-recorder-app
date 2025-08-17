import React, { useState } from 'react';
import ApplicationPicker from './ApplicationPicker';

// Simple modal for consent
const ConsentModal: React.FC<{ open: boolean; onConsent: () => void; onCancel: () => void }> = ({
  open,
  onConsent,
  onCancel,
}) => {
  if (!open) return null;
  return (
    <div
      style={{
        position: 'fixed',
        top: 0,
        left: 0,
        width: '100vw',
        height: '100vh',
        background: 'rgba(0,0,0,0.3)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        zIndex: 9999,
      }}
    >
      <div
        style={{
          background: '#fff',
          padding: 32,
          borderRadius: 12,
          maxWidth: 400,
          boxShadow: '0 2px 8px #aaa',
          textAlign: 'center',
        }}
      >
        <h3>Consent Required</h3>
        <p>
          Do you consent to screen and audio (if selected) recording? Your recording will include
          everything visible and audible in the selected sources.
        </p>
        <div style={{ marginTop: 24, display: 'flex', gap: 16, justifyContent: 'center' }}>
          <button
            onClick={onCancel}
            style={{ padding: '8px 16px', background: '#eee', border: 'none', borderRadius: 4 }}
          >
            Cancel
          </button>
          <button
            onClick={onConsent}
            style={{
              padding: '8px 16px',
              background: '#1976d2',
              color: '#fff',
              border: 'none',
              borderRadius: 4,
              fontWeight: 600,
            }}
          >
            I Consent
          </button>
        </div>
      </div>
    </div>
  );
};

// Modal for microphone permission
const MicPermissionModal: React.FC<{
  open: boolean;
  onProceed: () => void;
  onCancel: () => void;
}> = ({ open, onProceed, onCancel }) => {
  if (!open) return null;
  return (
    <div
      style={{
        position: 'fixed',
        top: 0,
        left: 0,
        width: '100vw',
        height: '100vh',
        background: 'rgba(0,0,0,0.3)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        zIndex: 9999,
      }}
    >
      <div
        style={{
          background: '#fff',
          padding: 32,
          borderRadius: 12,
          maxWidth: 400,
          boxShadow: '0 2px 8px #aaa',
          textAlign: 'center',
        }}
      >
        <h3>Microphone Permission</h3>
        <p>
          To record audio, the app needs access to your microphone. You will see a browser/Electron
          prompt. Please allow access to continue.
        </p>
        <div style={{ marginTop: 24, display: 'flex', gap: 16, justifyContent: 'center' }}>
          <button
            onClick={onCancel}
            style={{ padding: '8px 16px', background: '#eee', border: 'none', borderRadius: 4 }}
          >
            Cancel
          </button>
          <button
            onClick={onProceed}
            style={{
              padding: '8px 16px',
              background: '#1976d2',
              color: '#fff',
              border: 'none',
              borderRadius: 4,
              fontWeight: 600,
            }}
          >
            Proceed
          </button>
        </div>
      </div>
    </div>
  );
};

interface RecordingScreenProps {
  eventTitle: string;
  onCancel: () => void;
  onStart: (options: {
    displayMediaOptions: DisplayMediaStreamOptions;
    audioSource: 'system' | 'mic' | 'both' | 'none';
  }) => void;
}

type DisplayMediaStreamOptions = {
  video: boolean | MediaTrackConstraints;
  audio: boolean | MediaTrackConstraints;
};

const RecordingScreen: React.FC<RecordingScreenProps> = ({ eventTitle, onCancel, onStart }) => {
  const [audioSource, setAudioSource] = useState<'system' | 'mic' | 'both' | 'none'>('mic');
  const [error, setError] = useState<string | null>(null);
  const [selecting, setSelecting] = useState(false);
  const [showConsent, setShowConsent] = useState(false);
  const [showMicPrompt, setShowMicPrompt] = useState(false);
  const [showApplicationPicker, setShowApplicationPicker] = useState(false);
  const [selectedSourceId, setSelectedSourceId] = useState<string | null>(null);

  // Handler for consent
  const handleConsent = () => {
    setShowConsent(false);
    if (audioSource === 'mic' || audioSource === 'both') {
      setShowMicPrompt(true);
    } else {
      // Show application picker instead of directly starting
      setShowApplicationPicker(true);
    }
  };

  // Handler for microphone permission
  const handleMicProceed = async () => {
    setShowMicPrompt(false);
    setSelecting(true);
    setError(null);
    try {
      // Prompt for microphone permission
      await navigator.mediaDevices.getUserMedia({ audio: true });
      // Show application picker after getting mic permission
      setShowApplicationPicker(true);
    } catch {
      setError('Microphone permission denied or unavailable.');
    } finally {
      setSelecting(false);
    }
  };

  // Handler for application/source selection
  const handleSourceSelect = async (sourceId: string) => {
    setShowApplicationPicker(false);
    setSelectedSourceId(sourceId);
    setSelecting(true);
    setError(null);
    
    try {
      // Create display media options with the selected source
      const displayMediaOptions: DisplayMediaStreamOptions = {
        video: {
          mandatory: {
            chromeMediaSource: 'desktop',
            chromeMediaSourceId: sourceId,
          },
        } as any,
        audio: audioSource === 'none' ? false : {
          mandatory: {
            chromeMediaSource: 'desktop',
            chromeMediaSourceId: sourceId,
          },
        } as any,
      };
      
      onStart({ displayMediaOptions, audioSource });
    } catch (err) {
      setError('Failed to start recording with selected source.');
      console.error('Error starting recording:', err);
    } finally {
      setSelecting(false);
    }
  };

  // Handler for application picker cancellation
  const handleApplicationPickerCancel = () => {
    setShowApplicationPicker(false);
    setSelectedSourceId(null);
  };

  // // Main start logic
  // const handleStart = async () => {
  //   setSelecting(true);
  //   setError(null);
  //   try {
  //     // Prompt for screen/window selection
  //     const displayMediaOptions: DisplayMediaStreamOptions = {
  //       video: true,
  //       audio: audioSource === 'none' ? false : true,
  //     };
  //     // This will trigger the browser/Electron native picker
  //     await navigator.mediaDevices.getDisplayMedia(displayMediaOptions);
  //     onStart({ displayMediaOptions, audioSource });
  //   } catch {

  //     setError('Screen/window selection was cancelled or failed.');
  //   } finally {
  //     setSelecting(false);
  //   }
  // };

  return (
    <div
      style={{
        padding: 32,
        maxWidth: 500,
        margin: '40px auto',
        border: '1px solid #eee',
        borderRadius: 12,
        background: '#fff',
        boxShadow: '0 2px 8px #eee',
      }}
    >
      <h2 style={{ marginBottom: 24 }}>Start Recording: {eventTitle}</h2>
      <div style={{ marginBottom: 24 }}>
        <label style={{ fontWeight: 500 }}>Audio Source:</label>
        <div style={{ marginTop: 8 }}>
          <label style={{ marginRight: 16 }}>
            <input
              type="radio"
              name="audio"
              value="mic"
              checked={audioSource === 'mic'}
              onChange={() => setAudioSource('mic')}
            />{' '}
            Microphone
          </label>
          <label style={{ marginRight: 16 }}>
            <input
              type="radio"
              name="audio"
              value="system"
              checked={audioSource === 'system'}
              onChange={() => setAudioSource('system')}
            />{' '}
            System Audio
          </label>
          <label style={{ marginRight: 16 }}>
            <input
              type="radio"
              name="audio"
              value="both"
              checked={audioSource === 'both'}
              onChange={() => setAudioSource('both')}
            />{' '}
            Both
          </label>
          <label>
            <input
              type="radio"
              name="audio"
              value="none"
              checked={audioSource === 'none'}
              onChange={() => setAudioSource('none')}
            />{' '}
            None
          </label>
        </div>
      </div>
      <div style={{ fontSize: 13, color: '#666', marginBottom: 16 }}>
        You will be asked for permission before recording starts. Audio capture requires microphone
        access.
      </div>
      {error && <div style={{ color: 'red', marginBottom: 16 }}>{error}</div>}
      <div style={{ display: 'flex', gap: 16 }}>
        <button
          onClick={onCancel}
          style={{
            padding: '8px 16px',
            background: '#eee',
            border: 'none',
            borderRadius: 4,
            cursor: 'pointer',
          }}
        >
          Cancel
        </button>
        <button
          onClick={() => setShowConsent(true)}
          disabled={selecting}
          style={{
            padding: '8px 16px',
            background: '#1976d2',
            color: '#fff',
            border: 'none',
            borderRadius: 4,
            cursor: 'pointer',
            fontWeight: 600,
          }}
        >
          {selecting ? 'Opening Picker...' : 'Select Screen & Start'}
        </button>
      </div>
      <ConsentModal
        open={showConsent}
        onConsent={handleConsent}
        onCancel={() => setShowConsent(false)}
      />
      <MicPermissionModal
        open={showMicPrompt}
        onProceed={handleMicProceed}
        onCancel={() => setShowMicPrompt(false)}
      />
      <ApplicationPicker
        open={showApplicationPicker}
        onSelect={handleSourceSelect}
        onCancel={handleApplicationPickerCancel}
      />
    </div>
  );
};

export default RecordingScreen;
