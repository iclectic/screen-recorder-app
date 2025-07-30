import React, { useEffect, useState } from 'react';
import { createRoot } from 'react-dom/client';
import RecordingToolbar from './components/RecordingToolbar';

// Access ipcRenderer via contextBridge
const ipc = window.electron?.ipcRenderer;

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

const ToolbarApp = () => {
  const [elapsed, setElapsed] = useState(0);
  const [screenLabel, setScreenLabel] = useState<string | undefined>();
  const [isPaused, setIsPaused] = useState(false);

  useEffect(() => {
    if (!ipc) return;
    const updateHandler = (...args: unknown[]) => {
      const [, newElapsed, newLabel] = args as [unknown, number, string | undefined];
      setElapsed(newElapsed);
      setScreenLabel(newLabel);
    };
    ipc.on('toolbar-timer-update', updateHandler);
    return () => {
      // No off() method in minimal contextBridge, but would clean up here
    };
  }, []);

  const handleStop = () => {
    ipc?.send('toolbar-stop');
  };
  const handlePause = () => {
    setIsPaused(true);
    ipc?.send('toolbar-pause');
  };
  const handleResume = () => {
    setIsPaused(false);
    ipc?.send('toolbar-resume');
  };

  return (
    <RecordingToolbar
      elapsed={elapsed}
      onStop={handleStop}
      onPause={handlePause}
      onResume={handleResume}
      isPaused={isPaused}
      screenLabel={screenLabel}
    />
  );
};

const container = document.getElementById('root');
if (container) {
  createRoot(container).render(<ToolbarApp />);
}
