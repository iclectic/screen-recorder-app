import React, { useState } from 'react';
import { createRoot } from 'react-dom/client';
import Login from './components/Login';

const App = () => {
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | undefined>();
  const [isAuthenticated, setIsAuthenticated] = useState(false);

  const handleLogin = async (username: string, password: string) => {
    setLoading(true);
    setError(undefined);
    // TODO: Replace with real authentication logic
    await new Promise((res) => setTimeout(res, 1000));
    if (username === 'user' && password === 'pass') {
      setIsAuthenticated(true);
    } else {
      setError('Invalid credentials.');
    }
    setLoading(false);
  };

  if (!isAuthenticated) {
    return <Login onLogin={handleLogin} error={error} loading={loading} />;
  }

  return <h1>Screen Recorder App (Authenticated)</h1>;
};

const container = document.getElementById('root');
if (container) {
  const root = createRoot(container);
  root.render(<App />);
}
