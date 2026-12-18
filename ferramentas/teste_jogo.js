// Teste automático do Eco do Grimório. Abre o jogo local numa janela escondida do Electron
// e faz 8 checagens. Não usa internet nem agente. Rode pelo "Testar o jogo.cmd".
const { app, BrowserWindow } = require('electron');
const fs = require('fs');
const path = require('path');
const raiz = path.join(__dirname, '..');
const res = [];
const ok = (nome, passou, info) => res.push({ nome, passou: !!passou, info: info || '' });
const erros = [];

function glbValido(arq, variavel) {
  try {
    const txt = fs.readFileSync(path.join(raiz, 'models', arq), 'utf8');
    const m = txt.match(new RegExp(variavel + "\\s*=\\s*'([^']+)'"));
    return m && Buffer.from(m[1].slice(0, 16), 'base64').toString('latin1').startsWith('glTF');
  } catch (e) { return false; }
}

app.commandLine.appendSwitch('ignore-gpu-blocklist');
app.whenReady().then(async () => {
  // 1. Arquivos essenciais
  const faltando = ['index.html', 'vendor/three.min.js', 'vendor/GLTFLoader.js', 'models/mago.js', 'models/cenario.js']
    .filter(f => !fs.existsSync(path.join(raiz, f)));
  ok('Arquivos do jogo presentes', !faltando.length, faltando.join(', '));
  // 2. Modelos 3D válidos
  ok('Modelos do mago e do cenário válidos', glbValido('mago.js', 'MAGO_GLB') && glbValido('cenario.js', 'CENARIO_GLB'));

  const w = new BrowserWindow({ width: 1280, height: 720, show: false, webPreferences: { backgroundThrottling: false } });
  w.webContents.on('console-message', (...a) => {
    const d = a[0] && typeof a[0] === 'object' && 'level' in a[0] ? a[0] : { level: a[1], message: a[2] };
    if (d.level === 3 || d.level === 'error') erros.push(String(d.message).slice(0, 160));
  });
  let carregou = false;
  try { await w.loadFile(path.join(raiz, 'index.html')); carregou = true; } catch (e) { erros.push(String(e)); }
  // 3. Página abre
  ok('Página abre', carregou);
  await new Promise(r => setTimeout(r, 3000));
  const js = c => w.webContents.executeJavaScript(c).catch(e => { erros.push(String(e)); return null; });
  // 4. Motor 3D carregado
  ok('Three.js e GLTFLoader carregados', await js("!!(window.THREE && THREE.GLTFLoader)"));
  // 5. Interface principal
  const faltaUi = await js("['game','ghud','gfull','gmenu','joy','gspells'].filter(i=>!document.getElementById(i)).join(', ')");
  ok('Interface (HUD, joystick, botões) existe', faltaUi === '', faltaUi);
  // 6. Modo jogo (tela cheia) liga
  await js("(()=>{const s=document.getElementById('cutskip');if(s)s.dispatchEvent(new PointerEvent('pointerdown',{bubbles:true}))})()");
  await new Promise(r => setTimeout(r, 1500));
  await js("document.getElementById('gfull').click()");
  await new Promise(r => setTimeout(r, 1500));
  const gm = await js("(()=>{const g=document.querySelector('.game')||document.getElementById('game');const r=g.getBoundingClientRect();return {on:document.body.classList.contains('gm'),w:r.width,h:r.height,iw:innerWidth,ih:innerHeight}})()");
  ok('Modo jogo ocupa a tela toda', gm && gm.on && gm.w >= gm.iw - 2 && gm.h >= gm.ih - 2, gm ? `${gm.w}x${gm.h} de ${gm.iw}x${gm.ih}` : '');
  // 7. Cena 3D desenhando
  // (tira uma foto da janela e conta quantas cores diferentes aparecem: cena vazia = quase uma cor só)
  await new Promise(r => setTimeout(r, 2000));
  const c = await js("(()=>{const c=document.querySelector('canvas');return c?c.width:0})()");
  let cores = 0;
  try {
    const img = await w.webContents.capturePage(); if (process.env.FOTO) fs.writeFileSync(process.env.FOTO, img.toPNG());
    const bmp = img.toBitmap(), set = new Set();
    for (let i = 0; i < bmp.length; i += 4 * 97) set.add((bmp[i] >> 4) + ',' + (bmp[i + 1] >> 4) + ',' + (bmp[i + 2] >> 4));
    cores = set.size;
  } catch (e) { erros.push(String(e)); }
  ok('Cena 3D desenhando', c > 0 && cores > 40, `canvas ${c}px, ${cores} tons na tela`);
  // 8. Sem erros de JavaScript
  ok('Sem erros de JavaScript', !erros.length, erros.slice(0, 3).join(' | '));

  const passou = res.filter(r => r.passou).length;
  const linhas = res.map((r, i) => `${r.passou ? '[OK]  ' : '[FALHOU]'} ${i + 1}. ${r.nome}${r.info ? '  (' + r.info + ')' : ''}`);
  const texto = `Teste do Eco do Grimório — ${new Date().toLocaleString('pt-BR')}\n\n${linhas.join('\n')}\n\nResultado: ${passou} de ${res.length} checagens passaram.\n`;
  fs.writeFileSync(path.join(raiz, 'ultimo_teste.txt'), texto);
  process.stdout.write(texto);
  app.exit(passou === res.length ? 0 : 1);
});
