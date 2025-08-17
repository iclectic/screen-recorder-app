import { app, BrowserWindow, ipcMain, desktopCapturer, screen } from 'electron';
import path from 'path';
import keytar from 'keytar';

const SERVICE = app.getName();
let storedUsername: string | null = null;

let toolbarWindow: BrowserWindow | null = null;

function createToolbarWindow() {
  if (toolbarWindow) {
    toolbarWindow.show();
    return;
  }
  
  // Create a more robust toolbar window that stays visible when main app is minimized
  toolbarWindow = new BrowserWindow({
    width: 480, // Increased width to show all buttons including minimize/expand
    height: 80,
    frame: false,
    transparent: true, // Changed back to true for better visual integration
    alwaysOnTop: true,
    resizable: false,
    movable: true, // Enable movable for better drag functionality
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
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      nodeIntegration: false,
      contextIsolation: true,
      webSecurity: false, // Enable screen capture APIs
      allowRunningInsecureContent: true, // Allow media APIs
    },
  });
  
  // Listen for minimize event to show toolbar
  win.on('minimize', () => {
    if (toolbarWindow) {
      // Show the toolbar when main window is minimized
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
  
  // Hide toolbar when main window is restored from minimized state
  win.on('restore', () => {
    if (toolbarWindow) {
      toolbarWindow.hide();
    }
  });
  
  // Hide toolbar when main window gains focus
  win.on('focus', () => {
    if (toolbarWindow) {
      toolbarWindow.hide();
    }
  });
  
  // Show toolbar when main window loses focus (only if recording is active and minimized)
  win.on('blur', () => {
    if (toolbarWindow && win.isMinimized()) {
      // Only show toolbar if window is actually minimized, not just blurred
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

  // IPC for getting available applications and windows
  ipcMain.handle('get-available-sources', async () => {
    try {
      const sources = await desktopCapturer.getSources({
        types: ['window', 'screen'],
        thumbnailSize: { width: 150, height: 150 },
        fetchWindowIcons: true
      });
      
      // Transform sources to include necessary data for UI
      return sources.map(source => ({
        id: source.id,
        name: source.name,
        thumbnail: source.thumbnail.toDataURL(),
        appIcon: source.appIcon ? source.appIcon.toDataURL() : null,
        display_id: source.display_id,
        type: source.id.startsWith('screen:') ? 'screen' : 'window'
      }));
    } catch (error) {
      console.error('Error getting desktop sources:', error);
      throw error;
    }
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
