import React, { useRef, useState } from 'react';

interface RecordingToolbarProps {
  elapsed: number;
  onStop: () => void;
  onPause?: () => void;
  onResume?: () => void;
  isPaused?: boolean;
  screenLabel?: string;
}

const formatTime = (seconds: number) => {
  const m = Math.floor(seconds / 60).toString().padStart(2, '0');
  const s = (seconds % 60).toString().padStart(2, '0');
  return `${m}:${s}`;
};

export default function RecordingToolbar({ elapsed, onStop, onPause, onResume, isPaused, screenLabel }: RecordingToolbarProps) {
  // Drag state
  const toolbarRef = useRef<HTMLDivElement>(null);
  const [dragging, setDragging] = useState(false);
  const [offset, setOffset] = useState<{ x: number; y: number }>({ x: 0, y: 0 });
  const [position, setPosition] = useState<{ x: number; y: number }>({ x: 0, y: 0 });
  const [expanded, setExpanded] = useState(true);

  // Drag logic - improved for Electron
  const onMouseDown = (e: React.MouseEvent) => {
    e.preventDefault();
    setDragging(true);
    setOffset({ x: e.clientX - position.x, y: e.clientY - position.y });
    document.body.style.userSelect = 'none';
    document.body.style.cursor = 'grabbing';
  };
  
  const onMouseMove = (e: MouseEvent) => {
    if (!dragging) return;
    e.preventDefault();
    const newX = e.clientX - offset.x;
    const newY = e.clientY - offset.y;
    
    // Constrain to window bounds
    const maxX = window.innerWidth - (expanded ? 420 : 80);
    const maxY = window.innerHeight - 80;
    
    setPosition({ 
      x: Math.max(0, Math.min(newX, maxX)), 
      y: Math.max(0, Math.min(newY, maxY)) 
    });
  };
  
  const onMouseUp = (e: MouseEvent) => {
    e.preventDefault();
    setDragging(false);
    document.body.style.userSelect = '';
    document.body.style.cursor = '';
  };

  React.useEffect(() => {
    if (dragging) {
      document.addEventListener('mousemove', onMouseMove);
      document.addEventListener('mouseup', onMouseUp);
    } else {
      document.removeEventListener('mousemove', onMouseMove);
      document.removeEventListener('mouseup', onMouseUp);
    }
    return () => {
      document.removeEventListener('mousemove', onMouseMove);
      document.removeEventListener('mouseup', onMouseUp);
    };
  }, [dragging, offset]);

  return (
    <div
      ref={toolbarRef}
      style={{
        display: expanded ? 'flex' : 'block',
        alignItems: 'center',
        background: 'rgba(255,255,255,0.98)',
        border: '2px solid #d32f2f',
        borderRadius: 14,
        boxShadow: '0 4px 20px rgba(211, 47, 47, 0.3)',
        padding: expanded ? '12px 24px' : '6px 12px',
        position: 'absolute',
        top: position.y,
        left: position.x,
        zIndex: 99999,
        minWidth: expanded ? 320 : 60,
        maxWidth: expanded ? 420 : 80,
        userSelect: 'none',
        cursor: dragging ? 'grabbing' : 'grab',
        transition: dragging ? 'none' : 'box-shadow 0.2s',
        backdropFilter: 'blur(10px)',
      }}
      id="recording-toolbar"
      onMouseDown={onMouseDown}
    >
    <div style={{ marginRight: 16 }}>
      <span style={{
        display: 'inline-block',
        width: 16,
        height: 16,
        borderRadius: '50%',
        background: '#d32f2f',
        marginRight: 6,
        boxShadow: '0 0 8px 2px #d32f2f',
        animation: 'blink-dot 1s steps(2, start) infinite',
      }} />
    </div>
    <div style={{ flex: 1, fontWeight: 600, color: '#d32f2f', fontSize: 18 }}>
      Recording
      {screenLabel ? (
        <span style={{ color: '#333', fontWeight: 400, fontSize: 14, marginLeft: 8 }}>
          ({screenLabel})
        </span>
      ) : null}
      <span style={{ marginLeft: 12, color: '#555', fontWeight: 500, fontSize: 15 }}>
        {formatTime(elapsed)}
      </span>
    </div>
    {expanded && (
      <>
        <button
          onClick={isPaused ? onResume : onPause}
          style={{
            padding: '7px 13px',
            background: isPaused ? '#388e3c' : '#fbc02d',
            color: '#fff',
            border: 'none',
            borderRadius: 6,
            fontWeight: 600,
            fontSize: 15,
            marginLeft: 8,
            cursor: 'pointer',
            boxShadow: '0 2px 6px #5552',
            minWidth: 48,
          }}
        >
          {isPaused ? 'Resume' : 'Pause'}
        </button>
        <button
          onClick={onStop}
          style={{
            padding: '7px 16px',
            background: '#d32f2f',
            color: '#fff',
            border: 'none',
            borderRadius: 6,
            fontWeight: 600,
            fontSize: 15,
            marginLeft: 8,
            cursor: 'pointer',
            boxShadow: '0 2px 6px #d32f2f33',
          }}
        >
          Stop
        </button>
      </>
    )}
    <button
      onClick={() => setExpanded(e => !e)}
      style={{
        padding: expanded ? '7px 10px' : '6px 8px',
        marginLeft: expanded ? 10 : 0,
        background: '#fff',
        color: '#d32f2f',
        border: '1.5px solid #d32f2f',
        borderRadius: 5,
        fontWeight: 600,
        fontSize: 14,
        cursor: 'pointer',
        boxShadow: expanded ? '0 1px 3px #d32f2f22' : 'none',
        alignSelf: expanded ? 'auto' : 'center',
      }}
      title={expanded ? 'Collapse' : 'Expand'}
    >
      {expanded ? '−' : '+'}
    </button>
    <style>{`
      @keyframes blink-dot {
        0% { opacity: 1; }
        50% { opacity: 0.3; }
        100% { opacity: 1; }
      }
    `}</style>
  </div>
  );
}
