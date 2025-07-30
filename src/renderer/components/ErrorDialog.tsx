import React from 'react';

interface ErrorDialogProps {
  message: string;
  onRetry?: () => void;
  onClose: () => void;
  actionLabel?: string;
}

const ErrorDialog: React.FC<ErrorDialogProps> = ({ message, onRetry, onClose, actionLabel }) => {
  return (
    <div style={{ padding: 32, maxWidth: 400, margin: '40px auto', border: '1px solid #e57373', borderRadius: 12, background: '#fff', boxShadow: '0 2px 8px #fdd', color: '#b71c1c' }}>
      <h2>Error</h2>
      <div style={{ marginBottom: 24 }}>{message}</div>
      <div style={{ display: 'flex', gap: 12 }}>
        {onRetry && (
          <button onClick={onRetry} style={{ padding: '8px 16px', background: '#1976d2', color: '#fff', border: 'none', borderRadius: 4 }}>{actionLabel || 'Retry'}</button>
        )}
        <button onClick={onClose} style={{ padding: '8px 16px', background: '#eee', border: 'none', borderRadius: 4 }}>Close</button>
      </div>
    </div>
  );
};

export default ErrorDialog;
