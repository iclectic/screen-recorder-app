import React, { useState, useEffect } from 'react';
import { uploadChunk, completeUpload, getUploadedChunks } from '../api/upload';
import ErrorDialog from './ErrorDialog';

interface UploadDialogProps {
  file: File;
  onClose: () => void;
}

const CHUNK_SIZE = 5 * 1024 * 1024; // 5MB

const UploadDialog: React.FC<UploadDialogProps> = ({ file, onClose }) => {
  // Generate or restore uploadId and lastUploadedChunk from localStorage
  const [uploadId] = useState(() => {
    const existing = localStorage.getItem('uploadState');
    if (existing) {
      const state = JSON.parse(existing);
      if (state.fileName === file.name && state.fileSize === file.size) {
        return state.uploadId;
      }
    }
    // New upload
    const id = `${Date.now()}-${Math.random().toString(36).slice(2)}`;
    localStorage.setItem('uploadState', JSON.stringify({ uploadId: id, fileName: file.name, fileSize: file.size, lastChunk: -1 }));
    return id;
  });

  // Download format selection
  const [selectedFormat, setSelectedFormat] = useState('webm');
  
  const formatOptions = [
    { value: 'webm', label: 'WebM', extension: '.webm' },
    { value: 'mp4', label: 'MP4', extension: '.mp4' },
    { value: 'mov', label: 'MOV', extension: '.mov' },
    { value: 'avi', label: 'AVI', extension: '.avi' }
  ];

  const getDownloadFileName = () => {
    const baseName = file.name.replace(/\.[^/.]+$/, '') || 'recording';
    const selectedOption = formatOptions.find(opt => opt.value === selectedFormat);
    return baseName + (selectedOption?.extension || '.webm');
  };

  // Restore last uploaded chunk if possible
  useEffect(() => {
    const existing = localStorage.getItem('uploadState');
    if (existing) {
      const state = JSON.parse(existing);
      if (state.fileName === file.name && state.fileSize === file.size && typeof state.lastChunk === 'number') {
        setLastUploadedChunk(state.lastChunk);
      }
    }
  }, [file]);
  const [progress, setProgress] = useState(0);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [completed, setCompleted] = useState(false);
  const [lastUploadedChunk, setLastUploadedChunk] = useState<number>(-1);
  // const [fileId] = useState(() => `${Date.now()}-${Math.random().toString(36).slice(2)}`);
  const [retryChunk, setRetryChunk] = useState<number | null>(null);

  const totalChunks = Math.ceil(file.size / CHUNK_SIZE);

  // Optionally, query backend for already uploaded chunks here using uploadId
  // You can add a call like: const uploadedChunks = await getUploadedChunks(uploadId);

  const uploadFile = async (startChunk = lastUploadedChunk + 1) => {
    setUploading(true);
    setError(null);
    setCompleted(false);

    // Query backend for already uploaded chunks
    let uploadedChunks: number[] = [];
    try {
      uploadedChunks = await getUploadedChunks(uploadId);
    } catch {
      uploadedChunks = [];
    }

    for (let i = startChunk; i < totalChunks; i++) {
      if (uploadedChunks.includes(i)) {
        setLastUploadedChunk(i);
        setProgress(Math.round(((i + 1) / totalChunks) * 100));
        continue; // skip already uploaded
      }
      let success = false;
      let retries = 0;
      const maxRetries = 3;
      const start = i * CHUNK_SIZE;
      const end = Math.min(file.size, start + CHUNK_SIZE);
      const chunk = file.slice(start, end);
      while (!success && retries < maxRetries) {
        try {
          await uploadChunk(chunk, i, uploadId);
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
      // Persist upload state in localStorage
      localStorage.setItem('uploadState', JSON.stringify({
        uploadId,
        fileName: file.name,
        fileSize: file.size,
        lastChunk: i
      }));
    }
    await completeUpload(uploadId);
    setCompleted(true);
    setUploading(false);
    setRetryChunk(null);
    // Clear upload state from localStorage
    localStorage.removeItem('uploadState');
  };

  return (
    <div style={{ padding: 32, maxWidth: 400, margin: '40px auto', border: '1px solid #eee', borderRadius: 12, background: '#fff', boxShadow: '0 2px 8px #eee' }}>
      <h2>Upload Recording</h2>
      {/* Playback and Download options */}
      <div style={{ marginBottom: 16, marginTop: 8 }}>
        <video
          src={URL.createObjectURL(file)}
          controls
          style={{ width: '100%', borderRadius: 8, background: '#000', marginBottom: 8 }}
        />
        <div style={{ marginBottom: 12 }}>
          <label style={{ display: 'block', marginBottom: 6, fontWeight: 600, fontSize: 14 }}>
            Download Format:
          </label>
          <select
            value={selectedFormat}
            onChange={(e) => setSelectedFormat(e.target.value)}
            style={{
              width: '100%',
              padding: '8px 12px',
              borderRadius: 4,
              border: '1px solid #ddd',
              marginBottom: 8,
              fontSize: 14,
            }}
          >
            {formatOptions.map(option => (
              <option key={option.value} value={option.value}>
                {option.label} ({option.extension})
              </option>
            ))}
          </select>
          <a
            href={URL.createObjectURL(file)}
            download={getDownloadFileName()}
            style={{
              display: 'inline-block',
              padding: '10px 20px',
              background: '#388e3c',
              color: '#fff',
              borderRadius: 4,
              textDecoration: 'none',
              fontWeight: 600,
              fontSize: 14,
              width: '100%',
              textAlign: 'center',
              boxSizing: 'border-box',
            }}
          >
            📥 Download as {formatOptions.find(opt => opt.value === selectedFormat)?.label}
          </a>
        </div>
      </div>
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
