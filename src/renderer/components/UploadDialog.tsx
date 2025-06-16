import React, { useState } from 'react';
import { uploadChunk, completeUpload } from '../api/upload';
import ErrorDialog from './ErrorDialog';

interface UploadDialogProps {
  file: Blob;
  onClose: () => void;
}

const CHUNK_SIZE = 5 * 1024 * 1024; // 5MB

const UploadDialog: React.FC<UploadDialogProps> = ({ file, onClose }) => {
  const [progress, setProgress] = useState(0);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [completed, setCompleted] = useState(false);
  const [lastUploadedChunk, setLastUploadedChunk] = useState<number>(-1);
  // const [fileId] = useState(() => `${Date.now()}-${Math.random().toString(36).slice(2)}`);
  const [retryChunk, setRetryChunk] = useState<number | null>(null);

  const totalChunks = Math.ceil(file.size / CHUNK_SIZE);

  const uploadFile = async (startChunk = lastUploadedChunk + 1) => {
    setUploading(true);
    setError(null);
    setCompleted(false);
    for (let i = startChunk; i < totalChunks; i++) {
      let success = false;
      let retries = 0;
      const maxRetries = 3;
      const start = i * CHUNK_SIZE;
      const end = Math.min(file.size, start + CHUNK_SIZE);
      const chunk = file.slice(start, end);
      while (!success && retries < maxRetries) {
        try {
          await uploadChunk(chunk, i);
          success = true;
        } catch {

          retries++;
          if (retries >= maxRetries) {
            setError(`Failed to upload chunk ${i + 1}. Please check your network and retry.`);
            setUploading(false);
            setRetryChunk(i);
            return;
          }
        }
      }
      setLastUploadedChunk(i);
      setProgress(Math.round(((i + 1) / totalChunks) * 100));
    }
    await completeUpload();
    setCompleted(true);
    setUploading(false);
    setRetryChunk(null);
  };

  return (
    <div style={{ padding: 32, maxWidth: 400, margin: '40px auto', border: '1px solid #eee', borderRadius: 12, background: '#fff', boxShadow: '0 2px 8px #eee' }}>
      <h2>Upload Recording</h2>
      {completed ? (
        <div style={{ color: 'green', marginBottom: 16 }}>Upload complete!</div>
      ) : uploading ? (
        <>
          <div style={{ marginBottom: 12 }}>Uploading... {progress}%</div>
          <progress value={progress} max={100} style={{ width: '100%' }} />
        </>
      ) : (
        <>
          <div style={{ marginBottom: 16 }}>Ready to upload your recording?</div>
          <button onClick={() => uploadFile()} style={{ padding: '8px 16px', background: '#1976d2', color: '#fff', border: 'none', borderRadius: 4 }}>Start Upload</button>
        </>
      )}
      {error && (
        <ErrorDialog
          message={error}
          onRetry={retryChunk !== null ? () => uploadFile(retryChunk) : undefined}
          onClose={() => setError(null)}
          actionLabel="Resume Upload"
        />
      )}
      <button onClick={onClose} style={{ marginTop: 24, padding: '8px 16px', background: '#eee', border: 'none', borderRadius: 4 }}>Close</button>
    </div>
  );
};

export default UploadDialog;
