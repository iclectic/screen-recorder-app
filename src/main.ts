import { app, BrowserWindow, ipcMain, desktopCapturer } from 'electron';
import path from 'path';
import keytar from 'keytar';

const SERVICE = app.getName();
let storedUsername: string | null = null;

function createWindow() {
  console.log('Creating main window...');
  const win = new BrowserWindow({
    width: 1024,
    height: 768,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      nodeIntegration: false,
      contextIsolation: true,
      webSecurity: false, // Enable screen capture APIs
      allowRunningInsecureContent: true, // Allow media APIs
    },
  });
  win.loadFile(path.join(__dirname, '../dist/index.html'));
  win.webContents.openDevTools();
  
  // Enable media permissions for screen capture
  win.webContents.session.setPermissionRequestHandler((webContents, permission, callback) => {
    console.log('Permission requested:', permission);
    if (permission === 'media' || permission === 'display-capture') {
      callback(true); // Grant permission
    } else {
      callback(false);
    }
  });
  
  // Handle display media requests
  win.webContents.session.setDisplayMediaRequestHandler((request, callback) => {
    console.log('Display media requested');
    desktopCapturer.getSources({ types: ['window', 'screen'] }).then((sources) => {
      // Return the first available source (you can modify this to show a picker)
      callback({ video: sources[0], audio: 'loopback' });
    });
  });
  
  win.on('ready-to-show', () => {
    console.log('Main window is ready to show.');
  });
}


console.log('Electron app starting...');
app.whenReady().then(() => {
  console.log('Electron app is ready.');
  createWindow();

  // IPC for secure token storage
  ipcMain.handle('save-token', async (_event: Electron.IpcMainInvokeEvent, account: string, token: string) => {
    await keytar.setPassword(SERVICE, account, token);
    return true;
  });
  ipcMain.handle('get-token', async (_event: Electron.IpcMainInvokeEvent, account: string) => {
    return await keytar.getPassword(SERVICE, account);
  });
  ipcMain.handle('delete-token', async (_event: Electron.IpcMainInvokeEvent, account: string) => {
    await keytar.deletePassword(SERVICE, account);
    return true;
  });
  // Username (not as sensitive, but keep in memory for demo)
  ipcMain.handle('save-username', async (_event: Electron.IpcMainInvokeEvent, username: string) => {
    storedUsername = username;
    return true;
  });
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  ipcMain.handle('get-username', async (_event: Electron.IpcMainInvokeEvent) => {
    return storedUsername;
  });
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  ipcMain.handle('delete-username', async (_event: Electron.IpcMainInvokeEvent) => {
    storedUsername = null;
    return true;
  });

  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) createWindow();
  });
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
