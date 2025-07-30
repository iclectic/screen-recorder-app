import React, { useEffect, useRef, useState } from 'react';

interface ActiveRecordingProps {
  stream: MediaStream;
  onStop: (blob: Blob) => void;
  onCancel: () => void;
  onPause: () => void;
  onResume: () => void;
  isPaused: boolean;
  isSelfCapture?: boolean;
}

const ActiveRecording: React.FC<ActiveRecordingProps> = ({ stream, onStop, onCancel, onPause, onResume, isPaused, isSelfCapture }) => {
  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const [recording, setRecording] = useState(true);
  // removed local paused state, now controlled by parent

  const [timer, setTimer] = useState(0);
  const chunksRef = useRef<Blob[]>([]);
  const timerRef = useRef<NodeJS.Timeout | null>(null);

  useEffect(() => {
    // Start timer
    timerRef.current = setInterval(() => setTimer((t) => t + 1), 1000);
    // Start recording with format detection
    const supportedFormats = [
      'video/webm; codecs=vp9,opus',
      'video/webm; codecs=vp8,opus', 
      'video/mp4; codecs=h264,aac',
      'video/webm',
      'video/mp4'
    ];
    
    let selectedFormat = 'video/webm';
    for (const format of supportedFormats) {
      if (MediaRecorder.isTypeSupported(format)) {
        selectedFormat = format;
        break;
      }
    }
    
    console.log('Using recording format:', selectedFormat);
    const recorder = new MediaRecorder(stream, { mimeType: selectedFormat });
    mediaRecorderRef.current = recorder;
    recorder.ondataavailable = (e) => {
      if (e.data.size > 0) {
        chunksRef.current.push(e.data);
        setChunks((prev) => [...prev, e.data]);
      }
    };
    recorder.onstop = () => {
      if (timerRef.current) clearInterval(timerRef.current);
      setRecording(false);
      console.log('Recording stopped, chunks collected:', chunksRef.current.length);
      onStop(new Blob(chunksRef.current, { type: 'video/webm' }));
    };
    recorder.start(1000); // Request data every 1 second
    return () => {
      if (timerRef.current) clearInterval(timerRef.current);
      recorder.stream.getTracks().forEach((track) => track.stop());
      recorder.stop();
    };
     
  }, []);

  // Pause/Resume handled by parent via props


  const handleStop = () => {
    if (mediaRecorderRef.current && recording) {
      mediaRecorderRef.current.stop();
    }
  };

  const formatTime = (seconds: number) => {
    const m = Math.floor(seconds / 60).toString().padStart(2, '0');
    const s = (seconds % 60).toString().padStart(2, '0');
    return `${m}:${s}`;
  };

  return (
    <div style={{ padding: 32, maxWidth: 600, margin: '40px auto', border: '1px solid #eee', borderRadius: 12, background: '#fff', boxShadow: '0 2px 8px #eee' }}>
      <div style={{ display: 'flex', alignItems: 'center', marginBottom: 24 }}>
        <span style={{
          display: 'inline-block',
          width: 16,
          height: 16,
          borderRadius: '50%',
          background: recording ? '#d32f2f' : '#bbb',
          marginRight: 12,
          boxShadow: recording ? '0 0 8px 2px #d32f2f' : 'none',
          animation: recording ? 'blink-dot 1s steps(2, start) infinite' : 'none',
        }} />
        <span style={{ fontWeight: 600, color: recording ? '#d32f2f' : '#888', fontSize: 16 }}>
          {recording ? 'Recording is ACTIVE' : 'Recording stopped'}
        </span>
        <style>{`
          @keyframes blink-dot {
            0% { opacity: 1; }
            50% { opacity: 0.3; }
            100% { opacity: 1; }
          }
        `}</style>
      </div>
      <div style={{ marginBottom: 10, color: '#d32f2f', fontWeight: 500 }}>
        Recording is in progress. Your screen and audio are being captured.
      </div>
      {isSelfCapture ? (
        <div style={{
          width: '100%',
          borderRadius: 8,
          marginBottom: 16,
          background: '#fffbe6',
          border: '1px solid #ffe082',
          color: '#a67c00',
          padding: 24,
          textAlign: 'center',
        }}>
          <svg width="56" height="56" viewBox="0 0 56 56" fill="none" style={{marginBottom: 12}} xmlns="http://www.w3.org/2000/svg">
            <rect x="7" y="13" width="42" height="30" rx="4" fill="#ffe082" stroke="#a67c00" strokeWidth="2"/>
            <rect x="16" y="22" width="24" height="12" rx="2" fill="#fffde7" stroke="#a67c00" strokeWidth="1.5"/>
            <circle cx="28" cy="38" r="3" fill="#a67c00"/>
            <rect x="18" y="8" width="20" height="4" rx="2" fill="#ffe082" stroke="#a67c00" strokeWidth="1"/>
          </svg>
          <b>Preview hidden to prevent flicker.</b><br />
          You are recording this app window. Preview is disabled to avoid feedback loop.
        </div>
      ) : (
        <video
          style={{ width: '100%', borderRadius: 8, marginBottom: 16 }}
          autoPlay
          muted
          playsInline
          ref={videoEl => {
            if (videoEl && stream) videoEl.srcObject = stream;
          }}
        />
      )}
      <div style={{ marginBottom: 10, color: '#666', fontSize: 14 }}>
        Note: You may see permission prompts from your operating system or browser. Please grant access to screen and audio for recording to work.
      </div>
      <div style={{ marginBottom: 16, fontSize: 18 }}>
        <b>Status:</b> {isPaused ? 'Paused' : 'Recording'} | <b>Elapsed:</b> {formatTime(timer)}
      </div>
      <div style={{ display: 'flex', gap: 16 }}>
        {!isPaused ? (
          <button onClick={onPause} style={{ padding: '8px 16px' }}>Pause</button>
        ) : (
          <button onClick={onResume} style={{ padding: '8px 16px' }}>Resume</button>
        )}
        <button onClick={handleStop} style={{ padding: '8px 16px', background: '#d32f2f', color: '#fff', border: 'none', borderRadius: 4 }}>Stop</button>
        <button onClick={onCancel} style={{ padding: '8px 16px', background: '#eee', border: 'none', borderRadius: 4 }}>Cancel</button>
      </div>
    </div>
  );
};

export default ActiveRecording;
