import { app, BrowserWindow, dialog, ipcMain, desktopCapturer, screen } from 'electron';
import path from 'path';
import keytar from 'keytar';
import { chooseCaptureSource } from './desktop/capture';
import { writeMeetingMarkdown } from './desktop/markdown';
import type { DesktopMeeting } from './desktop/note';
import {
  deleteRecordingFile,
  loadMeetings,
  loadSpeakerNames,
  saveMeetings,
  saveRecordingFile,
  saveSpeakerNames,
} from './desktop/store';

const SERVICE = app.getName();
let storedUsername: string | null = null;
let pendingSourceId = '';

function notesRoot(): string {
  return path.join(app.getPath('userData'), 'nimiteim');
}

let toolbarWindow: BrowserWindow | null = null;

function createToolbarWindow() {
  if (toolbarWindow) {
    toolbarWindow.show();
    return;
  }
  
  // Create a more robust toolbar window that stays visible when main app is minimized
  toolbarWindow = new BrowserWindow({
    width: 420,
    height: 80,
    frame: false,
    transparent: true, // Changed back to true for better visual integration
    alwaysOnTop: true,
    resizable: false,
    movable: false, // This should be handled by React drag logic, not Electron
    skipTaskbar: false, // Show in taskbar so it's always accessible
    show: true,
    focusable: true,
    minimizable: false, // Prevent minimizing the toolbar
    maximizable: false, // Prevent maximizing the toolbar
    fullscreenable: false, // Prevent fullscreen
    hasShadow: true, // Add shadow for better visibility
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      nodeIntegration: false,
      contextIsolation: true,
    },
  });
  
  // Maximum level of always-on-top
  toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);
  toolbarWindow.setVisibleOnAllWorkspaces(true, { visibleOnFullScreen: true });
  
  // Remove window frame and allow custom dragging
  toolbarWindow.setSkipTaskbar(false);
  toolbarWindow.loadFile(path.join(__dirname, '../dist/toolbar.html'));
  toolbarWindow.on('closed', () => {
    toolbarWindow = null;
  });
}

function destroyToolbarWindow() {
  if (toolbarWindow) {
    toolbarWindow.close();
    toolbarWindow = null;
  }
}

function createWindow() {
  console.log('Creating main window...');
  const win = new BrowserWindow({
    width: 1024,
    height: 768,
    title: 'Nimiteim',
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      nodeIntegration: false,
      contextIsolation: true,
      webSecurity: false, // Enable screen capture APIs
      allowRunningInsecureContent: true, // Allow media APIs
    },
  });
  
  // Listen for minimize event to ensure toolbar stays visible
  win.on('minimize', () => {
    if (toolbarWindow) {
      // Force show the toolbar when main window is minimized
      toolbarWindow.show();
      toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);
      toolbarWindow.moveTop(); // Force to top of z-order
      
      // If on Windows, flash the toolbar window to get attention
      if (process.platform === 'win32') {
        toolbarWindow.flashFrame(true);
        setTimeout(() => {
          if (toolbarWindow) toolbarWindow.flashFrame(false);
        }, 1000);
      }
    }
  });
  
  // Also handle blur events
  win.on('blur', () => {
    if (toolbarWindow) {
      toolbarWindow.show();
      toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);
    }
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
  
  // Capture only the window the person selected. Never substitute another one.
  win.webContents.session.setDisplayMediaRequestHandler((_request, callback) => {
    desktopCapturer.getSources({ types: ['window', 'screen'] }).then((sources) => {
      const chosen = chooseCaptureSource(
        sources.map((source) => ({ id: source.id, name: source.name })),
        pendingSourceId,
      );
      const native = chosen ? sources.find((source) => source.id === chosen.id) : undefined;
      if (!native) {
        callback(null as unknown as Electron.Streams);
        return;
      }
      callback({ video: native, audio: 'loopback' });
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

  // IPC for recording toolbar
  ipcMain.handle('show-recording-toolbar', () => {
    createToolbarWindow();
    // Ensure the toolbar is visible and on top
    if (toolbarWindow) {
      toolbarWindow.show();
      toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);
      toolbarWindow.moveTop(); // Force to top of z-order
      
      // Position the toolbar in a visible area (top center of primary display)
      const { width } = toolbarWindow.getBounds();
      const primaryDisplay = screen.getPrimaryDisplay();
      const { width: screenWidth } = primaryDisplay.workAreaSize;
      toolbarWindow.setPosition(Math.floor((screenWidth - width) / 2), 20);
    }
    return true;
  });
  ipcMain.handle('hide-recording-toolbar', () => {
    destroyToolbarWindow();
    return true;
  });

  // Toolbar pause/resume handlers
  ipcMain.on('toolbar-pause', () => {
    // Forward to all renderer windows
    BrowserWindow.getAllWindows().forEach(win => {
      if (win !== toolbarWindow) {
        win.webContents.send('toolbar-pause');
      }
    });
  });
  ipcMain.on('toolbar-resume', () => {
    // Forward to all renderer windows
    BrowserWindow.getAllWindows().forEach(win => {
      if (win !== toolbarWindow) {
        win.webContents.send('toolbar-resume');
      }
    });
  });

  ipcMain.on('update-toolbar-timer', (_event, elapsed: number, screenLabel?: string) => {
    if (toolbarWindow) {
      toolbarWindow.webContents.send('toolbar-timer-update', elapsed, screenLabel);
    }
  });
  ipcMain.on('toolbar-stop', () => {
    // Relay stop event to renderer/main window
    BrowserWindow.getAllWindows().forEach(win => {
      if (win !== toolbarWindow) {
        win.webContents.send('toolbar-stop');
      }
    });
  });

  // This build cannot see which app holds the microphone. The offer stays quiet.
  ipcMain.handle('active-mic-app', () => null);
  ipcMain.handle('upcoming-events', () => []);
  ipcMain.handle('list-windows', async () => {
    const sources = await desktopCapturer.getSources({ types: ['window', 'screen'] });
    return sources.map((source) => ({ id: source.id, name: source.name }));
  });
  ipcMain.handle('prepare-capture', (_event, sourceId: string) => {
    pendingSourceId = typeof sourceId === 'string' ? sourceId : '';
    return true;
  });
  ipcMain.handle('save-recording', (_event, id: string, data: Uint8Array) => {
    return saveRecordingFile(notesRoot(), id, Buffer.from(data));
  });
  ipcMain.handle('load-meetings', () => loadMeetings(notesRoot()));
  ipcMain.handle('load-speaker-names', () => loadSpeakerNames(notesRoot()));
  ipcMain.handle('save-speaker-names', (_event, names: Record<string, string>) => {
    saveSpeakerNames(notesRoot(), names && typeof names === 'object' ? names : {});
    return true;
  });
  ipcMain.handle('save-meetings', (_event, meetings: DesktopMeeting[]) => {
    saveMeetings(notesRoot(), Array.isArray(meetings) ? meetings : []);
    return true;
  });
  ipcMain.handle('delete-recording', (_event, filePath: string) => {
    deleteRecordingFile(notesRoot(), filePath);
    return true;
  });
  ipcMain.handle('export-note', async (event, markdown: string, suggestedName: string) => {
    const parent = BrowserWindow.fromWebContents(event.sender);
    const safeName = typeof suggestedName === 'string' && suggestedName.trim()
      ? suggestedName.trim()
      : 'meeting.md';
    const options = {
      defaultPath: safeName.endsWith('.md') ? safeName : `${safeName}.md`,
      filters: [{ name: 'Markdown', extensions: ['md'] }],
    };
    const result = parent
      ? await dialog.showSaveDialog(parent, options)
      : await dialog.showSaveDialog(options);
    if (result.canceled || !result.filePath) return null;
    writeMeetingMarkdown(result.filePath, typeof markdown === 'string' ? markdown : '');
    return result.filePath;
  });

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
