// Mock authentication API for AutoAdvise
// WARNING: In production, always use HTTPS for API endpoints to protect credentials and tokens.

export interface AuthResponse {
  token: string;
  username: string;
}

export async function login(username: string, password: string): Promise<AuthResponse> {
  // Simulate network latency
  await new Promise((res) => setTimeout(res, 800));
  // Mock valid credentials
  if (username === 'user' && password === 'pass') {
    return {
      token: 'mock-token-12345',
      username,
    };
  }
  throw new Error('Invalid credentials');
}

export function logout() {
  // In a real API, you might notify the server or revoke the token
  return Promise.resolve();
}
