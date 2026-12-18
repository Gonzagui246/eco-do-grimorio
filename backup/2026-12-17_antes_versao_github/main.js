// Eco do Grimório — janela do jogo (Electron). Tudo local, sem navegador.
const { app, BrowserWindow, Menu, globalShortcut } = require('electron');
const path = require('path');
app.commandLine.appendSwitch('ignore-gpu-blocklist');
app.commandLine.appendSwitch('enable-gpu-rasterization');
app.commandLine.appendSwitch('force_high_performance_gpu');
function criar() {
  const w = new BrowserWindow({
    width: 1600, height: 900, minWidth: 960, minHeight: 600,
    backgroundColor: '#170d06', title: 'Eco do Grimório', show: false,
    webPreferences: { contextIsolation: true, backgroundThrottling: false }
  });
  Menu.setApplicationMenu(null);
  w.loadFile(path.join(__dirname, 'index.html'), { query: { app: '1' } });
  w.once('ready-to-show', () => { w.maximize(); w.show(); });
  // F11 = tela cheia · F12 = ferramentas de desenvolvedor
  w.webContents.on('before-input-event', (e, i) => {
    if (i.type !== 'keyDown') return;
    if (i.key === 'F11') { w.setFullScreen(!w.isFullScreen()); e.preventDefault(); }
    if (i.key === 'F12') { w.webContents.toggleDevTools(); e.preventDefault(); }
  });
}
app.whenReady().then(criar);
app.on('window-all-closed', () => app.quit());
