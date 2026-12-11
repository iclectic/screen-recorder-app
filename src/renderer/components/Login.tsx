import React, { useState } from 'react';

interface LoginProps {
  onLogin: (username: string, password: string) => void;
  error?: string;
  loading?: boolean;
}

const Login: React.FC<LoginProps> = ({ onLogin, error, loading }) => {
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [touched, setTouched] = useState({ username: false, password: false });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setTouched({ username: true, password: true });
    if (username && password) {
      onLogin(username, password);
    }
  };

  const isUsernameInvalid = touched.username && !username;
  const isPasswordInvalid = touched.password && !password;

  return (
    <div
      style={{
        maxWidth: 350,
        margin: '80px auto',
        padding: 24,
        boxShadow: '0 2px 8px #eee',
        borderRadius: 8,
      }}
    >
      <h2 style={{ textAlign: 'center', marginBottom: 8 }}>Nimiteim</h2>
      <p style={{ textAlign: 'center', marginTop: 0, marginBottom: 24, color: '#444' }}>
        Record the meeting on this computer. No bot joins the call.
      </p>
      <form onSubmit={handleSubmit}>
        <div style={{ marginBottom: 16 }}>
          <label htmlFor="username" style={{ display: 'block', marginBottom: 4 }}>
            Username
          </label>
          <input
            id="username"
            type="text"
            value={username}
            onChange={(e) => setUsername(e.target.value)}
            onBlur={() => setTouched((t) => ({ ...t, username: true }))}
            style={{
              width: '100%',
              padding: 8,
              border: isUsernameInvalid ? '1px solid red' : '#ccc',
              borderRadius: 4,
            }}
            autoComplete="username"
          />
          {isUsernameInvalid && (
            <div style={{ color: 'red', fontSize: 12 }}>Username is required</div>
          )}
        </div>
        <div style={{ marginBottom: 16 }}>
          <label htmlFor="password" style={{ display: 'block', marginBottom: 4 }}>
            Password
          </label>
          <input
            id="password"
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            onBlur={() => setTouched((t) => ({ ...t, password: true }))}
            style={{
              width: '100%',
              padding: 8,
              border: isPasswordInvalid ? '1px solid red' : '#ccc',
              borderRadius: 4,
            }}
            autoComplete="current-password"
          />
          {isPasswordInvalid && (
            <div style={{ color: 'red', fontSize: 12 }}>Password is required</div>
          )}
        </div>
        <button
          type="submit"
          disabled={loading}
          style={{
            width: '100%',
            padding: 10,
            background: '#1976d2',
            color: '#fff',
            border: 'none',
            borderRadius: 4,
            fontWeight: 600,
            cursor: 'pointer',
          }}
        >
          {loading ? 'Logging in...' : 'Login'}
        </button>
        {error && <div style={{ color: 'red', marginTop: 12, textAlign: 'center' }}>{error}</div>}
      </form>
    </div>
  );
};

export default Login;
