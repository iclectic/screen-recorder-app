import React, { useEffect, useRef, useState } from 'react';

interface ActiveRecordingProps {
  stream: MediaStream;
  onStop: (blob: Blob) => void;
  onCancel: () => void;
}

const ActiveRecording: React.FC<ActiveRecordingProps> = ({ stream, onStop, onCancel }) => {
  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const [recording, setRecording] = useState(true);
  const [paused, setPaused] = useState(false);
  const [timer, setTimer] = useState(0);
  const [chunks, setChunks] = useState<Blob[]>([]);
  const timerRef = useRef<NodeJS.Timeout | null>(null);

  useEffect(() => {
    // Start timer
    timerRef.current = setInterval(() => setTimer((t) => t + 1), 1000);
    // Start recording
    const recorder = new MediaRecorder(stream, { mimeType: 'video/webm; codecs=vp9,opus' });
    mediaRecorderRef.current = recorder;
    recorder.ondataavailable = (e) => {
      if (e.data.size > 0) setChunks((prev) => [...prev, e.data]);
    };
    recorder.onstop = () => {
      if (timerRef.current) clearInterval(timerRef.current);
      setRecording(false);
      onStop(new Blob(chunks, { type: 'video/webm' }));
    };
    recorder.start();
    return () => {
      if (timerRef.current) clearInterval(timerRef.current);
      recorder.stream.getTracks().forEach((track) => track.stop());
      recorder.stop();
    };
     
  }, []);

  const handlePause = () => {
    if (mediaRecorderRef.current && mediaRecorderRef.current.state === 'recording') {
      mediaRecorderRef.current.pause();
      setPaused(true);
      if (timerRef.current) clearInterval(timerRef.current);
    }
  };

  const handleResume = () => {
    if (mediaRecorderRef.current && mediaRecorderRef.current.state === 'paused') {
      mediaRecorderRef.current.resume();
      setPaused(false);
      timerRef.current = setInterval(() => setTimer((t) => t + 1), 1000);
    }
  };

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
      <video
        style={{ width: '100%', borderRadius: 8, marginBottom: 16 }}
        autoPlay
        muted
        playsInline
        ref={videoEl => {
          if (videoEl && stream) videoEl.srcObject = stream;
        }}
      />
      <div style={{ marginBottom: 10, color: '#666', fontSize: 14 }}>
        Note: You may see permission prompts from your operating system or browser. Please grant access to screen and audio for recording to work.
      </div>
      <div style={{ marginBottom: 16, fontSize: 18 }}>
        <b>Status:</b> {paused ? 'Paused' : 'Recording'} | <b>Elapsed:</b> {formatTime(timer)}
      </div>
      <div style={{ display: 'flex', gap: 16 }}>
        {!paused ? (
          <button onClick={handlePause} style={{ padding: '8px 16px' }}>Pause</button>
        ) : (
          <button onClick={handleResume} style={{ padding: '8px 16px' }}>Resume</button>
        )}
        <button onClick={handleStop} style={{ padding: '8px 16px', background: '#d32f2f', color: '#fff', border: 'none', borderRadius: 4 }}>Stop</button>
        <button onClick={onCancel} style={{ padding: '8px 16px', background: '#eee', border: 'none', borderRadius: 4 }}>Cancel</button>
      </div>
    </div>
  );
};

export default ActiveRecording;
