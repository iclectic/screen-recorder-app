// Electron Main Process: Secure storage using keytar
import keytar from 'keytar';
import { app } from 'electron';

const SERVICE = app.getName();

export async function saveToken(account: string, token: string) {
  await keytar.setPassword(SERVICE, account, token);
}

export async function getToken(account: string): Promise<string | null> {
  return await keytar.getPassword(SERVICE, account);
}

export async function deleteToken(account: string) {
  await keytar.deletePassword(SERVICE, account);
}
