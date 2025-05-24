import React, { useState, useEffect } from 'react';
import { createRoot } from 'react-dom/client';
import Login from './components/Login';
import { login as apiLogin, logout as apiLogout, AuthResponse } from './api/auth';

const TOKEN_KEY = 'autoadvise_token';

const SESSION_TIMEOUT_MS = 15 * 60 * 1000; // 15 minutes

const App = () => {
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | undefined>();
  const [token, setToken] = useState<string | null>(null);
  const [username, setUsername] = useState<string | null>(null);
  const [timeoutMsg, setTimeoutMsg] = useState<string | null>(null);
  const timeoutRef = React.useRef<number | null>(null);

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
      sessionStorage.setItem(TOKEN_KEY, res.token);
      sessionStorage.setItem('autoadvise_user', res.username);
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
    sessionStorage.removeItem(TOKEN_KEY);
    sessionStorage.removeItem('autoadvise_user');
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

  return (
    <div style={{ padding: 32 }}>
      <h1>Screen Recorder App (Authenticated)</h1>
      <p>
        Welcome, <b>{username}</b>!
      </p>
      <button onClick={handleLogout} style={{ marginTop: 16, padding: 8 }}>
        Logout
      </button>
    </div>
  );
};

const container = document.getElementById('root');
if (container) {
  const root = createRoot(container);
  root.render(<App />);
}
