import { spawn } from 'node:child_process';
import { readFileSync,writeFileSync,mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
const dir=new URL('./gecikme/',import.meta.url),a=JSON.parse(readFileSync(new URL('hesaplar.json',dir),'utf8')),truth=JSON.parse(readFileSync(new URL('cevap-anahtari.json',dir),'utf8'));
const profile=mkdtempSync(join(tmpdir(),'coffee-measure-')),port=9600+Math.floor(Math.random()*200);
const ch=spawn('C:/Program Files/Google/Chrome/Application/chrome.exe',['--headless=new',`--remote-debugging-port=${port}`,`--user-data-dir=${profile}`,'--no-first-run','about:blank'],{stdio:'ignore'});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));let ws;
for(let i=0;i<80;i++){try{const tabs=await(await fetch(`http://127.0.0.1:${port}/json/list`)).json();const t=tabs.find(x=>x.type==='page');if(t){ws=new WebSocket(t.webSocketDebuggerUrl);break}}catch{}await sleep(100)}
if(!ws)throw Error('Chrome açılamadı');await new Promise(r=>ws.addEventListener('open',r));let id=0;const wait=new Map();ws.addEventListener('message',e=>{const m=JSON.parse(e.data);if(m.id&&wait.has(m.id)){wait.get(m.id)(m);wait.delete(m.id)}});
const cdp=(method,params={})=>new Promise(r=>{const i=++id;wait.set(i,r);ws.send(JSON.stringify({id:i,method,params}))});
const js=async code=>(await cdp('Runtime.evaluate',{expression:code,awaitPromise:true,returnByValue:true})).result?.result?.value;
const until=async(code,ms=8000)=>{const start=Date.now();while(Date.now()-start<ms){if(await js(code))return true;await sleep(50)}throw Error('Ekran beklenirken süre aşıldı: '+code)};
await cdp('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:2,mobile:true});await cdp('Page.enable');await cdp('Page.navigate',{url:'http://localhost:8792/'});await until('!!document.querySelector("input[type=email]")');
await js(`(()=>{let e=document.querySelector('input[type=email]'),p=document.querySelector('input[type=password]');e.value=${JSON.stringify(a.emails.b1)};p.value=${JSON.stringify(a.password)};p.closest('form').requestSubmit()})()`);
await until('!!document.querySelector("[data-is=fire]")');
const fireStart=performance.now();await js('document.querySelector("[data-is=fire]").click()');await until('!!document.querySelector("#ara")');
await js('(()=>{let e=document.querySelector("#ara");e.value="Süt";e.dispatchEvent(new Event("input"))})()');await js('[...document.querySelectorAll("[data-i]")].find(x=>x.textContent.trim().includes("Süt"))?.click()');
await until('!!document.querySelector("[data-kisayol]")');await js('[...document.querySelectorAll("[data-kisayol]")].find(x=>x.textContent.includes("1 litre"))?.click()');await js('document.querySelector("#ileri")?.click()');await until('!!document.querySelector("[data-neden]")');const fireMs=performance.now()-fireStart;
if(process.env.FIRE_ONLY){await js('document.querySelector("[data-neden]").click()');await until('!!document.querySelector("#bitti")');const elapsed=Math.round(performance.now()-fireStart);const shot=await cdp('Page.captureScreenshot',{format:'jpeg',quality:88});writeFileSync('ekran-goruntuleri/simulasyon/fire-kaydedildi-acik.jpg',Buffer.from(shot.result.data,'base64'));console.log(JSON.stringify({fireToReasonMs:Math.round(fireMs),fireToSavedMs:elapsed,buttonTouches:5,searchEntries:1,note:'Chrome otomasyonu; insan arama süresi dahil değil.'}));ws.close();ch.kill();process.exit(0)}
await js('document.querySelector("#geri")?.click()');await js('document.querySelector("#geri")?.click()');await js('document.querySelector("#geri")?.click()');await until('!!document.querySelector("[data-is=sayim]")');
const values={'Dondurma':truth.physical.icecream/1000,'Espresso çekirdeği':truth.physical.espresso/1000,'Filtre kahve':truth.physical.filter/1000,'Hindi füme':truth.physical.turkey/1000,'Jambon':truth.physical.ham/1000,'Maden suyu':truth.physical.soda,'Roka':truth.physical.rocket/1000,'Sandviç ekmeği':truth.physical.bread,'Su 50 cl':truth.physical.water,'Süt':truth.physical.milk/1000,'Vanilya şurubu':truth.physical.syrup/1000,'Zeytin':truth.physical.olive/1000};
const countStart=performance.now();await js('document.querySelector("[data-is=sayim]").click()');await until('!!document.querySelector("h2.malzeme-adi")');const entered=[];
for(let i=0;i<12;i++){const name=await js('document.querySelector("h2.malzeme-adi")?.textContent.trim()');if(!(name in values))throw Error('Bilinmeyen malzeme '+name);entered.push([name,values[name]]);await js(`(()=>{let e=document.querySelector('#rakam')||document.querySelector('.rakam-kutu input')||document.querySelector('input[inputmode=decimal]');e.value=${JSON.stringify(String(values[name]).replace('.',','))};e.dispatchEvent(new Event('input',{bubbles:true}));document.querySelector('#ileri').click()})()`);}
await until('!!document.querySelector("#kaydet")');const countToReviewMs=performance.now()-countStart;
await js('document.querySelector("#kaydet").click()');await until('!!document.querySelector("#r-dosya")');const countToSaveMs=performance.now()-countStart;
const shot=await cdp('Page.captureScreenshot',{format:'jpeg',quality:88});writeFileSync('ekran-goruntuleri/simulasyon/gecikme-barista-sayim-kaydedildi-acik.jpg',Buffer.from(shot.result.data,'base64'));
await js('document.querySelector("#atla").click()');await until('!!document.querySelector("#bitti")');await js('document.querySelector("#bitti").click()');const countToEndMs=performance.now()-countStart;
const report={fireToReasonMs:Math.round(fireMs),fireButtonTouches:4,fireSearchEntries:1,countToReviewMs:Math.round(countToReviewMs),countToSaveMs:Math.round(countToSaveMs),countToEndMs:Math.round(countToEndMs),countButtonTouches:16,countNumericEntries:12,entered,note:'Chrome otomasyonu; fiziksel raf sayımı ve insan karar süresi dahil değil.'};writeFileSync(new URL('arayuz-olcum.json',dir),JSON.stringify(report,null,2));console.log(JSON.stringify(report));ws.close();ch.kill();

