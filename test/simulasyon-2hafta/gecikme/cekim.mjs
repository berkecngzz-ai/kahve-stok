// Yerel demo ekran görüntüleri: başsız Chrome + CDP. node --experimental-websocket .local-work/cekim.mjs <port> <hesap> <cikti-on-ek> <adimlar-json>
// adimlar: [{ad:"ozet", sekme:null|"Stok"|"Rapor", js?:"...", tam?:true}]
import { spawn } from 'node:child_process';
import { writeFileSync, mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const [port, hesapKey, onEk, adimJson] = process.argv.slice(2);
const accountData = JSON.parse(readFileSync(new URL('./hesaplar.json', import.meta.url), 'utf8'));
const hesap = accountData.emails[hesapKey] + ':' + accountData.password;
const adimlar = JSON.parse(adimJson);
const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const dbg = 9300 + Math.floor(Math.random() * 500);
const prof = mkdtempSync(join(tmpdir(), 'cekim-'));
const ch = spawn(CHROME, ['--headless=new', `--remote-debugging-port=${dbg}`, `--user-data-dir=${prof}`, '--no-first-run', 'about:blank'], { stdio: 'ignore' });
const bekle = (ms) => new Promise((r) => setTimeout(r, ms));
let ws;
for (let i = 0; i < 40; i++) {
  try {
    const l = await (await fetch(`http://127.0.0.1:${dbg}/json/list`)).json();
    const p = l.find((x) => x.type === 'page');
    if (p) { ws = new WebSocket(p.webSocketDebuggerUrl); break; }
  } catch {}
  await bekle(250);
}
await new Promise((r) => ws.addEventListener('open', r));
let id = 0; const bek = new Map();
ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.id && bek.has(m.id)) { bek.get(m.id)(m); bek.delete(m.id); } });
const cdp = (method, params = {}) => new Promise((r) => { const i = ++id; bek.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const js = async (expr) => (await cdp('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })).result?.result?.value;

await cdp('Emulation.setDeviceMetricsOverride', { width: 390, height: 844, deviceScaleFactor: 2, mobile: true });
await cdp('Page.enable');
await cdp('Page.navigate', { url: `http://localhost:${port}/` });
await bekle(2500);
const [eposta, sifre] = hesap.split(':');
await js(`(() => { const e=document.querySelector('input[type=email]'), s=document.querySelector('input[type=password]');
  e.value=${JSON.stringify(eposta)}; s.value=${JSON.stringify(sifre)};
  s.closest('form').requestSubmit(); })()`);
await bekle(3500);
const sakin = `(() => { if (!document.getElementById('cekim')) { const st=document.createElement('style'); st.id='cekim';
  st.textContent='*,*::before,*::after{animation:none!important;transition:none!important}'; document.head.appendChild(st);} })()`;
for (const a of adimlar) {
  if (a.sekme) {
    await js(`[...document.querySelectorAll('nav button, .alt-menu button, button')].find((b)=>b.textContent.trim()===${JSON.stringify(a.sekme)})?.click()`);
    await bekle(2500);
  }
  if (a.js) { await js(a.js); await bekle(1500); }
  for (const tema of a.temalar ?? ['acik', 'koyu']) {
    await cdp('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: tema === 'koyu' ? 'dark' : 'light' }] });
    await js(sakin); await js('window.scrollTo(0,0)'); await bekle(500);
    let clip;
    if (a.tam) {
      const h = await js('Math.max(document.documentElement.scrollHeight, 844)');
      await cdp('Emulation.setDeviceMetricsOverride', { width: 390, height: h, deviceScaleFactor: 2, mobile: true });
      await bekle(600);
    }
    const r = await cdp('Page.captureScreenshot', { format: 'jpeg', quality: 88 });
    if (a.tam) await cdp('Emulation.setDeviceMetricsOverride', { width: 390, height: 844, deviceScaleFactor: 2, mobile: true });
    const yol = `ekran-goruntuleri/simulasyon/${onEk}-${a.ad}-${tema}.jpg`;
    writeFileSync(yol, Buffer.from(r.result.data, 'base64'));
    console.log(yol, (await js(`document.querySelector('#icerik, main')?.innerText.replace(/\\s+/g,' ').slice(0,800)`)));
  }
}
ws.close(); ch.kill();

