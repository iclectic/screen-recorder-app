/* eslint-disable @typescript-eslint/no-require-imports */
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('electron', {
  ipcRenderer: {
    invoke: (...args) => ipcRenderer.invoke(...args),
    send: (...args) => ipcRenderer.send(...args),
    on: (...args) => ipcRenderer.on(...args),
  }
});

contextBridge.exposeInMainWorld('nimiteim', {
  listWindows: () => ipcRenderer.invoke('list-windows'),
  prepareCapture: (sourceId) => ipcRenderer.invoke('prepare-capture', sourceId),
  saveRecording: (id, bytes) => ipcRenderer.invoke('save-recording', id, bytes),
  loadMeetings: () => ipcRenderer.invoke('load-meetings'),
  saveMeetings: (meetings) => ipcRenderer.invoke('save-meetings', meetings),
  deleteRecording: (filePath) => ipcRenderer.invoke('delete-recording', filePath),
  activeMicApp: () => ipcRenderer.invoke('active-mic-app'),
  upcomingEvents: () => ipcRenderer.invoke('upcoming-events'),
});

