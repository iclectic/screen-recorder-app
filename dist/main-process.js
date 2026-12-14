/*
 * ATTENTION: The "eval" devtool has been used (maybe by default in mode: "development").
 * This devtool is neither made for production nor for readable output files.
 * It uses "eval()" calls to create a separate source file in the browser devtools.
 * If you are trying to read the output file, select a different devtool (https://webpack.js.org/configuration/devtool/)
 * or disable the default devtool with "devtool: false".
 * If you are looking for production-ready output files, see mode: "production" (https://webpack.js.org/configuration/mode/).
 */
/******/ (() => { // webpackBootstrap
/******/ 	"use strict";
/******/ 	var __webpack_modules__ = ({

/***/ "./src/desktop/capture.ts":
/*!********************************!*\
  !*** ./src/desktop/capture.ts ***!
  \********************************/
/***/ ((__unused_webpack_module, exports) => {

eval("\nObject.defineProperty(exports, \"__esModule\", ({ value: true }));\nexports.chooseCaptureSource = chooseCaptureSource;\nexports.captureRequest = captureRequest;\n/**\n * The recording uses the window the person selected.\n * A missing id does not fall back to another window.\n */\nfunction chooseCaptureSource(sources, selectedId) {\n    var _a;\n    if (!selectedId)\n        return null;\n    return (_a = sources.find((source) => source.id === selectedId)) !== null && _a !== void 0 ? _a : null;\n}\n/** What Electron is asked to capture. There is no participant list. */\nfunction captureRequest(source) {\n    return { video: source, audio: 'loopback' };\n}\n\n\n//# sourceURL=webpack://screen-recorder-app/./src/desktop/capture.ts?");

/***/ }),

/***/ "./src/desktop/store.ts":
/*!******************************!*\
  !*** ./src/desktop/store.ts ***!
  \******************************/
/***/ (function(__unused_webpack_module, exports, __webpack_require__) {

eval("\nvar __importDefault = (this && this.__importDefault) || function (mod) {\n    return (mod && mod.__esModule) ? mod : { \"default\": mod };\n};\nObject.defineProperty(exports, \"__esModule\", ({ value: true }));\nexports.notesLayout = notesLayout;\nexports.saveRecordingFile = saveRecordingFile;\nexports.recordingByteLength = recordingByteLength;\nexports.loadMeetings = loadMeetings;\nexports.saveMeetings = saveMeetings;\nexports.loadSpeakerNames = loadSpeakerNames;\nexports.saveSpeakerNames = saveSpeakerNames;\nexports.deleteRecordingFile = deleteRecordingFile;\nconst fs_1 = __importDefault(__webpack_require__(/*! fs */ \"fs\"));\nconst path_1 = __importDefault(__webpack_require__(/*! path */ \"path\"));\nconst idPattern = /^[A-Za-z0-9_-]{1,80}$/;\nfunction notesLayout(root) {\n    return {\n        meetingsFile: path_1.default.join(root, 'meetings.json'),\n        recordingsDir: path_1.default.join(root, 'recordings'),\n    };\n}\nfunction saveRecordingFile(root, id, bytes) {\n    assertId(id);\n    const { recordingsDir } = notesLayout(root);\n    fs_1.default.mkdirSync(recordingsDir, { recursive: true });\n    const filePath = path_1.default.join(recordingsDir, `${id}.webm`);\n    fs_1.default.writeFileSync(filePath, bytes);\n    return { path: filePath, byteLength: bytes.byteLength };\n}\nfunction recordingByteLength(filePath) {\n    if (!fs_1.default.existsSync(filePath))\n        return null;\n    return fs_1.default.statSync(filePath).size;\n}\nfunction loadMeetings(root) {\n    const { meetingsFile } = notesLayout(root);\n    if (!fs_1.default.existsSync(meetingsFile))\n        return [];\n    const parsed = JSON.parse(fs_1.default.readFileSync(meetingsFile, 'utf8'));\n    if (!Array.isArray(parsed))\n        return [];\n    return parsed;\n}\nfunction saveMeetings(root, meetings) {\n    fs_1.default.mkdirSync(root, { recursive: true });\n    const { meetingsFile } = notesLayout(root);\n    fs_1.default.writeFileSync(meetingsFile, JSON.stringify(meetings, null, 2));\n}\nfunction loadSpeakerNames(root) {\n    const file = path_1.default.join(root, 'speaker-names.json');\n    if (!fs_1.default.existsSync(file))\n        return {};\n    const parsed = JSON.parse(fs_1.default.readFileSync(file, 'utf8'));\n    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed))\n        return {};\n    const names = {};\n    for (const [id, name] of Object.entries(parsed)) {\n        if (typeof name === 'string' && name.trim() && id.trim())\n            names[id] = name.trim();\n    }\n    return names;\n}\nfunction saveSpeakerNames(root, names) {\n    fs_1.default.mkdirSync(root, { recursive: true });\n    fs_1.default.writeFileSync(path_1.default.join(root, 'speaker-names.json'), JSON.stringify(names, null, 2));\n}\nfunction deleteRecordingFile(root, filePath) {\n    const { recordingsDir } = notesLayout(root);\n    const resolvedDir = path_1.default.resolve(recordingsDir);\n    const resolvedFile = path_1.default.resolve(filePath);\n    if (resolvedFile !== resolvedDir && !resolvedFile.startsWith(resolvedDir + path_1.default.sep)) {\n        throw new Error('Refusing to delete a file outside the recordings folder.');\n    }\n    if (fs_1.default.existsSync(resolvedFile))\n        fs_1.default.unlinkSync(resolvedFile);\n}\nfunction assertId(id) {\n    if (!idPattern.test(id))\n        throw new Error('Invalid recording id.');\n}\n\n\n//# sourceURL=webpack://screen-recorder-app/./src/desktop/store.ts?");

/***/ }),

/***/ "./src/main.ts":
/*!*********************!*\
  !*** ./src/main.ts ***!
  \*********************/
/***/ (function(__unused_webpack_module, exports, __webpack_require__) {

eval("\nvar __awaiter = (this && this.__awaiter) || function (thisArg, _arguments, P, generator) {\n    function adopt(value) { return value instanceof P ? value : new P(function (resolve) { resolve(value); }); }\n    return new (P || (P = Promise))(function (resolve, reject) {\n        function fulfilled(value) { try { step(generator.next(value)); } catch (e) { reject(e); } }\n        function rejected(value) { try { step(generator[\"throw\"](value)); } catch (e) { reject(e); } }\n        function step(result) { result.done ? resolve(result.value) : adopt(result.value).then(fulfilled, rejected); }\n        step((generator = generator.apply(thisArg, _arguments || [])).next());\n    });\n};\nvar __importDefault = (this && this.__importDefault) || function (mod) {\n    return (mod && mod.__esModule) ? mod : { \"default\": mod };\n};\nObject.defineProperty(exports, \"__esModule\", ({ value: true }));\nconst electron_1 = __webpack_require__(/*! electron */ \"electron\");\nconst path_1 = __importDefault(__webpack_require__(/*! path */ \"path\"));\nconst keytar_1 = __importDefault(__webpack_require__(/*! keytar */ \"keytar\"));\nconst capture_1 = __webpack_require__(/*! ./desktop/capture */ \"./src/desktop/capture.ts\");\nconst store_1 = __webpack_require__(/*! ./desktop/store */ \"./src/desktop/store.ts\");\nconst SERVICE = electron_1.app.getName();\nlet storedUsername = null;\nlet pendingSourceId = '';\nfunction notesRoot() {\n    return path_1.default.join(electron_1.app.getPath('userData'), 'nimiteim');\n}\nlet toolbarWindow = null;\nfunction createToolbarWindow() {\n    if (toolbarWindow) {\n        toolbarWindow.show();\n        return;\n    }\n    // Create a more robust toolbar window that stays visible when main app is minimized\n    toolbarWindow = new electron_1.BrowserWindow({\n        width: 420,\n        height: 80,\n        frame: false,\n        transparent: true, // Changed back to true for better visual integration\n        alwaysOnTop: true,\n        resizable: false,\n        movable: false, // This should be handled by React drag logic, not Electron\n        skipTaskbar: false, // Show in taskbar so it's always accessible\n        show: true,\n        focusable: true,\n        minimizable: false, // Prevent minimizing the toolbar\n        maximizable: false, // Prevent maximizing the toolbar\n        fullscreenable: false, // Prevent fullscreen\n        hasShadow: true, // Add shadow for better visibility\n        webPreferences: {\n            preload: path_1.default.join(__dirname, 'preload.js'),\n            nodeIntegration: false,\n            contextIsolation: true,\n        },\n    });\n    // Maximum level of always-on-top\n    toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);\n    toolbarWindow.setVisibleOnAllWorkspaces(true, { visibleOnFullScreen: true });\n    // Remove window frame and allow custom dragging\n    toolbarWindow.setSkipTaskbar(false);\n    toolbarWindow.loadFile(path_1.default.join(__dirname, '../dist/toolbar.html'));\n    toolbarWindow.on('closed', () => {\n        toolbarWindow = null;\n    });\n}\nfunction destroyToolbarWindow() {\n    if (toolbarWindow) {\n        toolbarWindow.close();\n        toolbarWindow = null;\n    }\n}\nfunction createWindow() {\n    console.log('Creating main window...');\n    const win = new electron_1.BrowserWindow({\n        width: 1024,\n        height: 768,\n        title: 'Nimiteim',\n        webPreferences: {\n            preload: path_1.default.join(__dirname, 'preload.js'),\n            nodeIntegration: false,\n            contextIsolation: true,\n            webSecurity: false, // Enable screen capture APIs\n            allowRunningInsecureContent: true, // Allow media APIs\n        },\n    });\n    // Listen for minimize event to ensure toolbar stays visible\n    win.on('minimize', () => {\n        if (toolbarWindow) {\n            // Force show the toolbar when main window is minimized\n            toolbarWindow.show();\n            toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);\n            toolbarWindow.moveTop(); // Force to top of z-order\n            // If on Windows, flash the toolbar window to get attention\n            if (process.platform === 'win32') {\n                toolbarWindow.flashFrame(true);\n                setTimeout(() => {\n                    if (toolbarWindow)\n                        toolbarWindow.flashFrame(false);\n                }, 1000);\n            }\n        }\n    });\n    // Also handle blur events\n    win.on('blur', () => {\n        if (toolbarWindow) {\n            toolbarWindow.show();\n            toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);\n        }\n    });\n    win.loadFile(path_1.default.join(__dirname, '../dist/index.html'));\n    win.webContents.openDevTools();\n    // Enable media permissions for screen capture\n    win.webContents.session.setPermissionRequestHandler((webContents, permission, callback) => {\n        console.log('Permission requested:', permission);\n        if (permission === 'media' || permission === 'display-capture') {\n            callback(true); // Grant permission\n        }\n        else {\n            callback(false);\n        }\n    });\n    // Capture only the window the person selected. Never substitute another one.\n    win.webContents.session.setDisplayMediaRequestHandler((_request, callback) => {\n        electron_1.desktopCapturer.getSources({ types: ['window', 'screen'] }).then((sources) => {\n            const chosen = (0, capture_1.chooseCaptureSource)(sources.map((source) => ({ id: source.id, name: source.name })), pendingSourceId);\n            const native = chosen ? sources.find((source) => source.id === chosen.id) : undefined;\n            if (!native) {\n                callback(null);\n                return;\n            }\n            callback({ video: native, audio: 'loopback' });\n        });\n    });\n    win.on('ready-to-show', () => {\n        console.log('Main window is ready to show.');\n    });\n}\nconsole.log('Electron app starting...');\nelectron_1.app.whenReady().then(() => {\n    console.log('Electron app is ready.');\n    createWindow();\n    // IPC for recording toolbar\n    electron_1.ipcMain.handle('show-recording-toolbar', () => {\n        createToolbarWindow();\n        // Ensure the toolbar is visible and on top\n        if (toolbarWindow) {\n            toolbarWindow.show();\n            toolbarWindow.setAlwaysOnTop(true, 'screen-saver', 2);\n            toolbarWindow.moveTop(); // Force to top of z-order\n            // Position the toolbar in a visible area (top center of primary display)\n            const { width } = toolbarWindow.getBounds();\n            const primaryDisplay = electron_1.screen.getPrimaryDisplay();\n            const { width: screenWidth } = primaryDisplay.workAreaSize;\n            toolbarWindow.setPosition(Math.floor((screenWidth - width) / 2), 20);\n        }\n        return true;\n    });\n    electron_1.ipcMain.handle('hide-recording-toolbar', () => {\n        destroyToolbarWindow();\n        return true;\n    });\n    // Toolbar pause/resume handlers\n    electron_1.ipcMain.on('toolbar-pause', () => {\n        // Forward to all renderer windows\n        electron_1.BrowserWindow.getAllWindows().forEach(win => {\n            if (win !== toolbarWindow) {\n                win.webContents.send('toolbar-pause');\n            }\n        });\n    });\n    electron_1.ipcMain.on('toolbar-resume', () => {\n        // Forward to all renderer windows\n        electron_1.BrowserWindow.getAllWindows().forEach(win => {\n            if (win !== toolbarWindow) {\n                win.webContents.send('toolbar-resume');\n            }\n        });\n    });\n    electron_1.ipcMain.on('update-toolbar-timer', (_event, elapsed, screenLabel) => {\n        if (toolbarWindow) {\n            toolbarWindow.webContents.send('toolbar-timer-update', elapsed, screenLabel);\n        }\n    });\n    electron_1.ipcMain.on('toolbar-stop', () => {\n        // Relay stop event to renderer/main window\n        electron_1.BrowserWindow.getAllWindows().forEach(win => {\n            if (win !== toolbarWindow) {\n                win.webContents.send('toolbar-stop');\n            }\n        });\n    });\n    // This build cannot see which app holds the microphone. The offer stays quiet.\n    electron_1.ipcMain.handle('active-mic-app', () => null);\n    electron_1.ipcMain.handle('upcoming-events', () => []);\n    electron_1.ipcMain.handle('list-windows', () => __awaiter(void 0, void 0, void 0, function* () {\n        const sources = yield electron_1.desktopCapturer.getSources({ types: ['window', 'screen'] });\n        return sources.map((source) => ({ id: source.id, name: source.name }));\n    }));\n    electron_1.ipcMain.handle('prepare-capture', (_event, sourceId) => {\n        pendingSourceId = typeof sourceId === 'string' ? sourceId : '';\n        return true;\n    });\n    electron_1.ipcMain.handle('save-recording', (_event, id, data) => {\n        return (0, store_1.saveRecordingFile)(notesRoot(), id, Buffer.from(data));\n    });\n    electron_1.ipcMain.handle('load-meetings', () => (0, store_1.loadMeetings)(notesRoot()));\n    electron_1.ipcMain.handle('load-speaker-names', () => (0, store_1.loadSpeakerNames)(notesRoot()));\n    electron_1.ipcMain.handle('save-speaker-names', (_event, names) => {\n        (0, store_1.saveSpeakerNames)(notesRoot(), names && typeof names === 'object' ? names : {});\n        return true;\n    });\n    electron_1.ipcMain.handle('save-meetings', (_event, meetings) => {\n        (0, store_1.saveMeetings)(notesRoot(), Array.isArray(meetings) ? meetings : []);\n        return true;\n    });\n    electron_1.ipcMain.handle('delete-recording', (_event, filePath) => {\n        (0, store_1.deleteRecordingFile)(notesRoot(), filePath);\n        return true;\n    });\n    // IPC for secure token storage\n    electron_1.ipcMain.handle('save-token', (_event, account, token) => __awaiter(void 0, void 0, void 0, function* () {\n        yield keytar_1.default.setPassword(SERVICE, account, token);\n        return true;\n    }));\n    electron_1.ipcMain.handle('get-token', (_event, account) => __awaiter(void 0, void 0, void 0, function* () {\n        return yield keytar_1.default.getPassword(SERVICE, account);\n    }));\n    electron_1.ipcMain.handle('delete-token', (_event, account) => __awaiter(void 0, void 0, void 0, function* () {\n        yield keytar_1.default.deletePassword(SERVICE, account);\n        return true;\n    }));\n    // Username (not as sensitive, but keep in memory for demo)\n    electron_1.ipcMain.handle('save-username', (_event, username) => __awaiter(void 0, void 0, void 0, function* () {\n        storedUsername = username;\n        return true;\n    }));\n    // eslint-disable-next-line @typescript-eslint/no-unused-vars\n    electron_1.ipcMain.handle('get-username', (_event) => __awaiter(void 0, void 0, void 0, function* () {\n        return storedUsername;\n    }));\n    // eslint-disable-next-line @typescript-eslint/no-unused-vars\n    electron_1.ipcMain.handle('delete-username', (_event) => __awaiter(void 0, void 0, void 0, function* () {\n        storedUsername = null;\n        return true;\n    }));\n    electron_1.app.on('activate', () => {\n        if (electron_1.BrowserWindow.getAllWindows().length === 0)\n            createWindow();\n    });\n});\nelectron_1.app.on('window-all-closed', () => {\n    if (process.platform !== 'darwin')\n        electron_1.app.quit();\n});\n\n\n//# sourceURL=webpack://screen-recorder-app/./src/main.ts?");

/***/ }),

/***/ "electron":
/*!***************************!*\
  !*** external "electron" ***!
  \***************************/
/***/ ((module) => {

module.exports = require("electron");

/***/ }),

/***/ "fs":
/*!*********************!*\
  !*** external "fs" ***!
  \*********************/
/***/ ((module) => {

module.exports = require("fs");

/***/ }),

/***/ "keytar":
/*!*************************!*\
  !*** external "keytar" ***!
  \*************************/
/***/ ((module) => {

module.exports = require("keytar");

/***/ }),

/***/ "path":
/*!***********************!*\
  !*** external "path" ***!
  \***********************/
/***/ ((module) => {

module.exports = require("path");

/***/ })

/******/ 	});
/************************************************************************/
/******/ 	// The module cache
/******/ 	var __webpack_module_cache__ = {};
/******/ 	
/******/ 	// The require function
/******/ 	function __webpack_require__(moduleId) {
/******/ 		// Check if module is in cache
/******/ 		var cachedModule = __webpack_module_cache__[moduleId];
/******/ 		if (cachedModule !== undefined) {
/******/ 			return cachedModule.exports;
/******/ 		}
/******/ 		// Create a new module (and put it into the cache)
/******/ 		var module = __webpack_module_cache__[moduleId] = {
/******/ 			// no module.id needed
/******/ 			// no module.loaded needed
/******/ 			exports: {}
/******/ 		};
/******/ 	
/******/ 		// Execute the module function
/******/ 		__webpack_modules__[moduleId].call(module.exports, module, module.exports, __webpack_require__);
/******/ 	
/******/ 		// Return the exports of the module
/******/ 		return module.exports;
/******/ 	}
/******/ 	
/************************************************************************/
/******/ 	
/******/ 	// startup
/******/ 	// Load entry module and return exports
/******/ 	// This entry module is referenced by other modules so it can't be inlined
/******/ 	var __webpack_exports__ = __webpack_require__("./src/main.ts");
/******/ 	
/******/ })()
;