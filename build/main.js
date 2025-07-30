"use strict";
var __awaiter = (this && this.__awaiter) || function (thisArg, _arguments, P, generator) {
    function adopt(value) { return value instanceof P ? value : new P(function (resolve) { resolve(value); }); }
    return new (P || (P = Promise))(function (resolve, reject) {
        function fulfilled(value) { try { step(generator.next(value)); } catch (e) { reject(e); } }
        function rejected(value) { try { step(generator["throw"](value)); } catch (e) { reject(e); } }
        function step(result) { result.done ? resolve(result.value) : adopt(result.value).then(fulfilled, rejected); }
        step((generator = generator.apply(thisArg, _arguments || [])).next());
    });
};
const { app, BrowserWindow, ipcMain, desktopCapturer } = require('electron');
const path = require('path');
const keytar = require('keytar');
const SERVICE = app.getName();
let storedUsername = null;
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
    ipcMain.handle('save-token', (_event, account, token) => __awaiter(void 0, void 0, void 0, function* () {
        yield keytar.setPassword(SERVICE, account, token);
        return true;
    }));
    ipcMain.handle('get-token', (_event, account) => __awaiter(void 0, void 0, void 0, function* () {
        return yield keytar.getPassword(SERVICE, account);
    }));
    ipcMain.handle('delete-token', (_event, account) => __awaiter(void 0, void 0, void 0, function* () {
        yield keytar.deletePassword(SERVICE, account);
        return true;
    }));
    // Username (not as sensitive, but keep in memory for demo)
    ipcMain.handle('save-username', (_event, username) => __awaiter(void 0, void 0, void 0, function* () {
        storedUsername = username;
        return true;
    }));
    ipcMain.handle('get-username', (_event) => __awaiter(void 0, void 0, void 0, function* () {
        return storedUsername;
    }));
    ipcMain.handle('delete-username', (_event) => __awaiter(void 0, void 0, void 0, function* () {
        storedUsername = null;
        return true;
    }));
    app.on('activate', () => {
        if (BrowserWindow.getAllWindows().length === 0)
            createWindow(SERVICE);
    });
});
app.on('window-all-closed', () => {
    if (process.platform !== 'darwin')
        app.quit();
});
