import React, { useEffect, useRef, useState } from 'react';

import type { CaptureSource } from '../../desktop/capture';
import {
  askMeetings,
  fieldsFor,
  templateLabel,
  templateOrder,
  type AskHit,
  type DesktopMeeting,
} from '../../desktop/note';
import {
  discardRecording,
  editField,
  editReview,
  idleSession,
  keepRecording,
  markKept,
  pauseRecording,
  resumeRecording,
  startRecording,
  stopRecording,
  tickRecording,
  type DesktopSession,
  type FilePort,
} from '../../desktop/session';

interface NotesBridge {
  listWindows: () => Promise<CaptureSource[]>;
  prepareCapture: (sourceId: string) => Promise<boolean>;
  saveRecording: (
    id: string,
    bytes: Uint8Array,
  ) => Promise<{ path: string; byteLength: number }>;
  loadMeetings: () => Promise<DesktopMeeting[]>;
  saveMeetings: (meetings: DesktopMeeting[]) => Promise<boolean>;
  deleteRecording: (filePath: string) => Promise<boolean>;
}

declare global {
  interface Window {
    nimiteim?: NotesBridge;
  }
}

const DesktopNotes: React.FC = () => {
  const [session, setSession] = useState<DesktopSession>(idleSession());
  const [meetings, setMeetings] = useState<DesktopMeeting[]>([]);
  const [windows, setWindows] = useState<CaptureSource[] | null>(null);
  const [windowError, setWindowError] = useState<string | null>(null);
  const [openId, setOpenId] = useState<string | null>(null);
  const [question, setQuestion] = useState('');
  const [hits, setHits] = useState<AskHit[] | null>(null);
  const sessionRef = useRef(session);
  const recorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const streamRef = useRef<MediaStream | null>(null);
  const savedLength = useRef<{ path: string; byteLength: number } | null>(null);

  useEffect(() => {
    sessionRef.current = session;
  }, [session]);

  useEffect(() => {
    const bridge = window.nimiteim;
    if (!bridge) return;
    bridge
      .loadMeetings()
      .then((loaded) => setMeetings(Array.isArray(loaded) ? loaded : []))
      .catch(() => setMeetings([]));
  }, []);

  useEffect(() => {
    if (session.phase !== 'recording') return;
    const timer = window.setInterval(() => {
      setSession((current) => tickRecording(current));
    }, 1000);
    return () => window.clearInterval(timer);
  }, [session.phase]);

  const files = (): FilePort => ({
    async write(id, bytes) {
      const bridge = window.nimiteim;
      if (!bridge) throw new Error('Recording on this computer needs the Nimiteim desktop app.');
      const saved = await bridge.saveRecording(id, bytes);
      savedLength.current = saved;
      return saved.path;
    },
    async byteLength(filePath) {
      const saved = savedLength.current;
      if (saved && saved.path === filePath) return saved.byteLength;
      return null;
    },
    async remove(filePath) {
      await window.nimiteim?.deleteRecording(filePath);
    },
  });

  const stopTracks = () => {
    streamRef.current?.getTracks().forEach((track) => track.stop());
    streamRef.current = null;
  };

  const showWindows = async () => {
    setWindowError(null);
    setHits(null);
    const bridge = window.nimiteim;
    if (!bridge) {
      setWindowError('Recording on this computer needs the Nimiteim desktop app.');
      return;
    }
    try {
      const listed = await bridge.listWindows();
      setWindows(listed);
    } catch (error) {
      setWindowError(error instanceof Error ? error.message : 'Could not list windows.');
    }
  };

  const begin = async (source: CaptureSource) => {
    const id = `rec-${crypto.randomUUID().replace(/-/g, '')}`;
    const next = startRecording(sessionRef.current, source, id);
    if (next.phase === 'failed') {
      setSession(next);
      return;
    }
    try {
      await window.nimiteim?.prepareCapture(source.id);
      const stream = await navigator.mediaDevices.getDisplayMedia({ video: true, audio: true });
      streamRef.current = stream;
      chunksRef.current = [];
      const recorder = new MediaRecorder(stream);
      recorderRef.current = recorder;
      recorder.ondataavailable = (event) => {
        if (event.data.size > 0) chunksRef.current.push(event.data);
      };
      recorder.onstop = () => {
        void finish(new Blob(chunksRef.current, { type: recorder.mimeType || 'video/webm' }));
      };
      recorder.start(1000);
      setWindows(null);
      sessionRef.current = next;
      setSession(next);
    } catch (error) {
      stopTracks();
      setSession({
        ...idleSession(),
        phase: 'failed',
        error: error instanceof Error ? error.message : 'The window could not be recorded.',
      });
    }
  };

  const finish = async (blob: Blob) => {
    stopTracks();
    const bytes = new Uint8Array(await blob.arrayBuffer());
    const reviewed = await stopRecording(sessionRef.current, bytes, files());
    setSession(reviewed);
  };

  const pause = () => {
    if (recorderRef.current?.state === 'recording') recorderRef.current.pause();
    setSession((current) => pauseRecording(current));
  };

  const resume = () => {
    if (recorderRef.current?.state === 'paused') recorderRef.current.resume();
    setSession((current) => resumeRecording(current));
  };

  const stop = () => {
    const recorder = recorderRef.current;
    if (recorder && recorder.state !== 'inactive') recorder.stop();
    else void finish(new Blob(chunksRef.current));
  };

  const keep = async () => {
    const meeting = keepRecording(session, new Date().toISOString());
    if (!meeting) return;
    const next = [meeting, ...meetings.filter((item) => item.id !== meeting.id)];
    await window.nimiteim?.saveMeetings(next);
    setMeetings(next);
    setOpenId(meeting.id);
    setSession(markKept(session));
  };

  const discard = async () => {
    const recorder = recorderRef.current;
    if (recorder) recorder.onstop = null;
    const next = await discardRecording(sessionRef.current, files());
    stopTracks();
    if (recorder && recorder.state !== 'inactive') recorder.stop();
    sessionRef.current = next;
    setSession(next);
  };

  const search = () => {
    setHits(askMeetings(meetings, question));
  };

  const open = meetings.find((meeting) => meeting.id === openId) ?? null;
  const live = session.phase === 'recording' || session.phase === 'paused';
  const specs = fieldsFor(session.template);

  return (
    <main style={{ maxWidth: 760, margin: '0 auto', padding: '32px 20px 64px', fontFamily: 'sans-serif', color: '#1a1a1a' }}>
      <h1 style={{ fontSize: 28, marginBottom: 8 }}>Nimiteim</h1>
      <p style={{ marginTop: 0, color: '#444' }}>
        Record a window you already have open. The note stays on this computer. Nothing joins the call.
      </p>

      {session.phase === 'failed' && session.error && (
        <p style={{ color: '#8a1f1f' }}>{session.error}</p>
      )}
      {session.phase === 'kept' && <p>Kept on this computer.</p>}
      {session.phase === 'discarded' && <p>Discarded. The audio file was deleted.</p>}

      {!live && session.phase !== 'review' && (
        <section>
          <button onClick={showWindows} style={primaryButton}>
            Record a window
          </button>
          {windowError && <p style={{ color: '#8a1f1f' }}>{windowError}</p>}
          {windows && (
            <div style={{ marginTop: 16 }}>
              <p>Choose the window to record.</p>
              {windows.length === 0 && <p>No windows are available.</p>}
              {windows.map((source) => (
                <button
                  key={source.id}
                  onClick={() => void begin(source)}
                  style={{ ...secondaryButton, display: 'block', width: '100%', textAlign: 'left', marginBottom: 8 }}
                >
                  {source.name}
                </button>
              ))}
            </div>
          )}
        </section>
      )}

      {live && (
        <section style={card}>
          <p style={{ fontWeight: 700, color: '#9b1c1c', marginTop: 0 }}>
            {session.phase === 'paused' ? 'Paused' : 'Recording'}
            {session.sourceName ? ` · ${session.sourceName}` : ''}
          </p>
          <p>{formatElapsed(session.elapsedSeconds)}</p>
          <div style={{ display: 'flex', gap: 8 }}>
            {session.phase === 'recording' ? (
              <button onClick={pause} style={secondaryButton}>Pause</button>
            ) : (
              <button onClick={resume} style={secondaryButton}>Resume</button>
            )}
            <button onClick={stop} style={stopButton}>Stop</button>
            <button onClick={() => void discard()} style={secondaryButton}>Discard</button>
          </div>
        </section>
      )}

      {session.phase === 'review' && (
        <section style={card}>
          <h2 style={{ marginTop: 0 }}>Review</h2>
          {session.notice && <p>{session.notice}</p>}
          <label>
            Title
            <input
              value={session.title}
              placeholder={session.sourceName || 'Desktop recording'}
              onChange={(event) => setSession(editReview(session, { title: event.target.value }))}
              style={field}
            />
          </label>
          <label>
            Note shape
            <select
              value={session.template}
              onChange={(event) =>
                setSession(
                  editReview(session, {
                    template: event.target.value as DesktopSession['template'],
                  }),
                )
              }
              style={field}
            >
              {templateOrder.map((template) => (
                <option key={template} value={template}>
                  {templateLabel(template)}
                </option>
              ))}
            </select>
          </label>
          <label>
            Transcript lines
            <textarea
              value={session.lines.join('\n')}
              onChange={(event) => setSession(editReview(session, { transcript: event.target.value }))}
              rows={6}
              style={field}
            />
          </label>
          {specs.map((spec, index) => (
            <label key={spec.name}>
              {spec.name}
              <textarea
                value={session.fieldTexts[index] ?? ''}
                onChange={(event) => setSession(editField(session, index, event.target.value))}
                rows={2}
                style={field}
              />
            </label>
          ))}
          <div style={{ display: 'flex', gap: 8 }}>
            <button onClick={() => void keep()} style={primaryButton}>Keep</button>
            <button onClick={() => void discard()} style={secondaryButton}>Discard</button>
          </div>
        </section>
      )}

      {!live && session.phase !== 'review' && (
        <section style={{ marginTop: 36 }}>
          <h2>Ask</h2>
          <form
            onSubmit={(event) => {
              event.preventDefault();
              search();
            }}
            style={{ display: 'flex', gap: 8 }}
          >
            <input
              value={question}
              onChange={(event) => setQuestion(event.target.value)}
              placeholder="shipping date, owner, decision"
              style={{ ...field, marginTop: 0 }}
            />
            <button type="submit" style={secondaryButton}>Search</button>
          </form>
          {hits && hits.length === 0 && (
            <p>No matching lines in what you kept on this computer.</p>
          )}
          {hits?.map((hit) => (
            <button
              key={`${hit.meetingId}-${hit.quote}`}
              onClick={() => setOpenId(hit.meetingId)}
              style={{ ...card, display: 'block', width: '100%', textAlign: 'left', cursor: 'pointer' }}
            >
              <div style={{ color: '#555', fontSize: 13 }}>
                {hit.source} · {hit.meetingTitle}
                {hit.startMs != null ? ` · ${formatElapsed(Math.floor(hit.startMs / 1000))}` : ''}
              </div>
              <div>{hit.quote}</div>
            </button>
          ))}

          <h2>On this computer</h2>
          {meetings.length === 0 && <p>Nothing is kept on this computer yet.</p>}
          {meetings.map((meeting) => (
            <button
              key={meeting.id}
              onClick={() => setOpenId(meeting.id)}
              style={{ ...card, display: 'block', width: '100%', textAlign: 'left', cursor: 'pointer' }}
            >
              <strong>{meeting.title}</strong>
              <div style={{ color: '#555' }}>{templateLabel(meeting.template)} · on this computer</div>
            </button>
          ))}
          {open && (
            <article style={card}>
              <h3 style={{ marginTop: 0 }}>{open.title}</h3>
              {open.transcriptNotice && <p>{open.transcriptNotice}</p>}
              {open.summary && <p>{open.summary}</p>}
              {open.transcript.length === 0 && <p>No transcript lines.</p>}
              {open.transcript.map((line) => (
                <p key={line.id}>
                  <strong>{line.speakerLabel}. </strong>
                  {line.text}
                </p>
              ))}
            </article>
          )}
        </section>
      )}
    </main>
  );
};

function formatElapsed(total: number): string {
  const minutes = Math.floor(total / 60).toString().padStart(2, '0');
  const seconds = (total % 60).toString().padStart(2, '0');
  return `${minutes}:${seconds}`;
}

const primaryButton: React.CSSProperties = {
  padding: '10px 16px',
  background: '#1a73e8',
  color: '#fff',
  border: 'none',
  borderRadius: 8,
  fontWeight: 600,
};

const secondaryButton: React.CSSProperties = {
  padding: '10px 16px',
  background: '#f3f3f3',
  border: '1px solid #ddd',
  borderRadius: 8,
};

const stopButton: React.CSSProperties = {
  ...primaryButton,
  background: '#9b1c1c',
};

const card: React.CSSProperties = {
  marginTop: 16,
  padding: 16,
  border: '1px solid #e6e6e6',
  borderRadius: 12,
  background: '#fff',
};

const field: React.CSSProperties = {
  display: 'block',
  width: '100%',
  margin: '6px 0 14px',
  padding: 8,
  boxSizing: 'border-box',
  borderRadius: 8,
  border: '1px solid #ccc',
};

export default DesktopNotes;
